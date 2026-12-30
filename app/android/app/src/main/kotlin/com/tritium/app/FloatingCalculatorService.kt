package com.tritium.app

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.SoundEffectConstants
import android.view.ViewConfiguration
import android.view.WindowManager
import android.widget.FrameLayout
import io.flutter.embedding.android.FlutterTextureView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs
import kotlin.math.min

/**
 * Shows the calculator in a small window over other apps.
 *
 * Android's own picture-in-picture does not pass touches to the app, so this
 * uses an overlay window. It holds a second Flutter engine that runs
 * `floatingMain` in `main.dart`. Being a foreground service keeps it alive
 * while other apps are used.
 */
class FloatingCalculatorService : Service() {
    private lateinit var windowManager: WindowManager
    private lateinit var params: WindowManager.LayoutParams
    private var engine: FlutterEngine? = null
    private var flutterView: FlutterView? = null
    private var window: DragLayout? = null
    private var channel: MethodChannel? = null
    private var collapsed = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        // Android requires the notification within seconds of the start, even
        // if the service then stops.
        showNotification()
        if (!Settings.canDrawOverlays(this)) {
            stopSelf()
            return
        }
        instance = this
        openWindow()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_CLOSE) stopSelf()
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        instance = null
        channel?.setMethodCallHandler(null)
        flutterView?.detachFromFlutterEngine()
        window?.let(windowManager::removeView)
        engine?.destroy()
        super.onDestroy()
    }

    /** Rotating the screen or folding the device changes the space there is. */
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        if (window != null) layoutWindow()
    }

    /** Makes the window read the saved theme and settings again. */
    fun refresh() {
        channel?.invokeMethod("refresh", null)
    }

    private fun openWindow() {
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val engine = FlutterEngine(this).also { this.engine = it }
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).also(::handleCalls)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                FlutterInjector.instance().flutterLoader().findAppBundlePath(),
                "floatingMain"
            )
        )

        // A texture, unlike the default surface, can have transparent corners.
        val view = FlutterView(this, FlutterTextureView(this).apply { isOpaque = false })
        view.attachToFlutterEngine(engine)
        flutterView = view
        // Without an activity nothing else tells Flutter that it is visible.
        engine.lifecycleChannel.appIsResumed()

        @Suppress("DEPRECATION") // The only type before Android 8.
        val type =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                WindowManager.LayoutParams.TYPE_PHONE
            }
        params = WindowManager.LayoutParams(
            0,
            0,
            type,
            // Leaves the keyboard and the back button to the app below.
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = resources.displayMetrics.widthPixels // Moved into view below.
            y = dp(MARGIN + BAR_HEIGHT)
        }
        fitToScreen()
        window = DragLayout(this).apply { addView(view) }
        windowManager.addView(window, params)
    }

    private fun handleCalls(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "close" -> stopSelf()
                "openApp" -> {
                    startActivity(appIntent().addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    stopSelf()
                }
                "setCollapsed" -> {
                    collapsed = call.arguments as Boolean
                    layoutWindow()
                }
                "copy" -> {
                    val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    clipboard.setPrimaryClip(
                        ClipData.newPlainText("Tritium", call.arguments as String)
                    )
                }
                "feedback" -> {
                    if (call.argument<Boolean>("vibrate") == true) {
                        window?.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                    }
                    if (call.argument<Boolean>("click") == true) {
                        window?.playSoundEffect(SoundEffectConstants.CLICK)
                    }
                }
                else -> {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
            }
            result.success(null)
        }
    }

    // --- Size and position ----------------------------------------------------

    private fun layoutWindow() {
        fitToScreen()
        windowManager.updateViewLayout(window, params)
    }

    /** Shrinks the window on small screens and keeps all of it visible. */
    private fun fitToScreen() {
        val screen = resources.displayMetrics
        val margin = dp(MARGIN)
        params.width = min(dp(WIDTH), screen.widthPixels - 2 * margin)
        params.height =
            if (collapsed) dp(BAR_HEIGHT) else min(dp(HEIGHT), screen.heightPixels - 2 * margin)
        params.x = params.x.coerceIn(0, screen.widthPixels - params.width)
        params.y = params.y.coerceIn(0, screen.heightPixels - params.height)
    }

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    /** Moves the window when its title bar is dragged; Flutter gets the taps. */
    @SuppressLint("ViewConstructor")
    private inner class DragLayout(context: Context) : FrameLayout(context) {
        private val slop = ViewConfiguration.get(context).scaledTouchSlop
        private var onBar = false
        private var touchX = 0f
        private var touchY = 0f
        private var startX = 0
        private var startY = 0

        override fun onInterceptTouchEvent(event: MotionEvent): Boolean {
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    onBar = event.y < dp(BAR_HEIGHT)
                    // Screen coordinates, because the window itself moves.
                    touchX = event.rawX
                    touchY = event.rawY
                    startX = params.x
                    startY = params.y
                }
                MotionEvent.ACTION_MOVE ->
                    return onBar &&
                        (abs(event.rawX - touchX) > slop || abs(event.rawY - touchY) > slop)
            }
            return false
        }

        @SuppressLint("ClickableViewAccessibility")
        override fun onTouchEvent(event: MotionEvent): Boolean {
            if (event.actionMasked == MotionEvent.ACTION_MOVE && onBar) {
                params.x = startX + (event.rawX - touchX).toInt()
                params.y = startY + (event.rawY - touchY).toInt()
                layoutWindow()
            }
            return true
        }
    }

    // --- Notification -----------------------------------------------------------

    /**
     * The notification that a foreground service must have. Users of Android 13
     * and later see it only if they allow notifications; the window can always
     * be closed by its own button.
     */
    private fun showNotification() {
        @Suppress("DEPRECATION") // Notifications had no channels before Android 8.
        val builder =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                getSystemService(NotificationManager::class.java).createNotificationChannel(
                    NotificationChannel(
                        NOTIFICATION_CHANNEL,
                        getString(R.string.floating_calculator),
                        NotificationManager.IMPORTANCE_LOW
                    )
                )
                Notification.Builder(this, NOTIFICATION_CHANNEL)
            } else {
                Notification.Builder(this)
            }
        val close = PendingIntent.getService(
            this,
            0,
            Intent(this, javaClass).setAction(ACTION_CLOSE),
            PendingIntent.FLAG_IMMUTABLE
        )
        val open = PendingIntent.getActivity(this, 0, appIntent(), PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION") // Its replacement needs an icon that is never shown.
        val notification = builder
            .setSmallIcon(R.drawable.ic_floating)
            .setContentTitle(getString(R.string.floating_calculator))
            .setContentIntent(open)
            .addAction(0, getString(R.string.floating_close), close)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun appIntent() = Intent(this, MainActivity::class.java)

    companion object {
        /** The channel name in `floating_window.dart`. */
        const val CHANNEL = "com.tritium.app/floating"

        private const val ACTION_CLOSE = "com.tritium.app.CLOSE_FLOATING"
        private const val NOTIFICATION_CHANNEL = "floating_calculator"
        private const val NOTIFICATION_ID = 1

        // In dp. BAR_HEIGHT must equal barHeight in floating_window.dart.
        private const val WIDTH = 264
        private const val HEIGHT = 392
        private const val BAR_HEIGHT = 40
        private const val MARGIN = 12

        /** The open window, if any. Set while the service runs. */
        @SuppressLint("StaticFieldLeak")
        var instance: FloatingCalculatorService? = null
            private set

        fun start(context: Context) {
            val intent = Intent(context, FloatingCalculatorService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
    }
}
