package com.tritium.app

import android.content.Intent
import android.content.pm.ApplicationInfo
import android.net.Uri
import android.os.Bundle
import android.os.StrictMode
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /** Whether the user was sent to the settings to allow the floating window. */
    private var awaitingPermission = false

    /** Answers the calls of `floating_window.dart`. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FloatingCalculatorService.CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "open" -> {
                    val allowed = Settings.canDrawOverlays(this)
                    if (allowed) openFloatingCalculator()
                    result.success(allowed)
                }
                "requestPermission" -> {
                    awaitingPermission = true
                    startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.fromParts("package", packageName, null)
                        )
                    )
                    result.success(null)
                }
                "refresh" -> {
                    FloatingCalculatorService.instance?.refresh()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        if (!awaitingPermission) return
        awaitingPermission = false
        if (Settings.canDrawOverlays(this)) openFloatingCalculator()
    }

    private fun openFloatingCalculator() {
        FloatingCalculatorService.start(this)
        moveTaskToBack(true)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        val isDebuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (isDebuggable) {
            StrictMode.setThreadPolicy(
                StrictMode.ThreadPolicy.Builder()
                    .detectAll()
                    .penaltyLog()
                    .build()
            )
            StrictMode.setVmPolicy(
                StrictMode.VmPolicy.Builder()
                    .detectLeakedClosableObjects()
                    .detectActivityLeaks()
                    .penaltyLog()
                    .build()
            )
        }
        super.onCreate(savedInstanceState)
    }
}
