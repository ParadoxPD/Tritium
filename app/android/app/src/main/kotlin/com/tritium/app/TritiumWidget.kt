package com.tritium.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews

/**
 * A calculator on the home screen. Each placed widget keeps its own input and
 * result in shared preferences, because Android may stop the process between
 * two taps.
 */
abstract class TritiumWidget(private val layout: Int) : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, widgetIds: IntArray) {
        for (id in widgetIds) draw(context, manager, id)
    }

    override fun onDeleted(context: Context, widgetIds: IntArray) {
        for (id in widgetIds) saved(context, id).edit().clear().apply()
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action != ACTION_KEY) return
        val key = intent.getStringExtra(EXTRA_KEY) ?: return
        val id = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID
        )
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return
        press(saved(context, id), key)
        draw(context, AppWidgetManager.getInstance(context), id)
    }

    private fun press(saved: SharedPreferences, key: String) {
        val input = saved.getString(INPUT, null).orEmpty()
        val result = saved.getString(RESULT, null) ?: "0"
        val edit = saved.edit()
        when (key) {
            "AC" -> edit.clear()
            "DEL" -> edit.putString(INPUT, WidgetCalculator.deleteLast(input))
            "Ans" -> edit.putString(INPUT, limited(WidgetCalculator.insertAnswer(input, result), input))
            "=" -> if (input.isNotEmpty()) {
                edit.putString(RESULT, WidgetCalculator.evaluate(input)).putString(INPUT, "")
            }
            else -> edit.putString(INPUT, limited(input + key, input))
        }
        edit.apply()
    }

    private fun limited(input: String, previous: String) =
        if (input.length <= MAX_INPUT) input else previous

    private fun draw(context: Context, manager: AppWidgetManager, id: Int) {
        val saved = saved(context, id)
        val views = RemoteViews(context.packageName, layout)
        views.setTextViewText(
            R.id.input_display,
            saved.getString(INPUT, null).orEmpty().ifEmpty { "0" }
        )
        views.setTextViewText(R.id.result_display, saved.getString(RESULT, null) ?: "0")
        for ((view, key) in KEYS) {
            views.setOnClickPendingIntent(view, keyIntent(context, id, key))
        }
        manager.updateAppWidget(id, views)
    }

    private fun keyIntent(context: Context, id: Int, key: String): PendingIntent {
        val intent = Intent(context, javaClass)
            .setAction(ACTION_KEY)
            // Android ignores extras when it compares intents. The address makes
            // every key of every widget distinct, so they never mix.
            .setData(Uri.fromParts("tritium", "$id/$key", null))
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            .putExtra(EXTRA_KEY, key)
        return PendingIntent.getBroadcast(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun saved(context: Context, id: Int): SharedPreferences =
        context.getSharedPreferences("TritiumWidget_$id", Context.MODE_PRIVATE)

    private companion object {
        const val ACTION_KEY = "com.tritium.app.WIDGET_KEY"
        const val EXTRA_KEY = "key"
        const val INPUT = "input"
        const val RESULT = "result"
        const val MAX_INPUT = 200

        /** The text each button adds, or the name of what it does. */
        val KEYS = listOf(
            R.id.btn_0 to "0", R.id.btn_1 to "1", R.id.btn_2 to "2", R.id.btn_3 to "3",
            R.id.btn_4 to "4", R.id.btn_5 to "5", R.id.btn_6 to "6", R.id.btn_7 to "7",
            R.id.btn_8 to "8", R.id.btn_9 to "9", R.id.btn_dot to ".",
            R.id.btn_add to "+", R.id.btn_subtract to "-",
            R.id.btn_multiply to "×", R.id.btn_divide to "÷",
            R.id.btn_power to "^", R.id.btn_sqrt to "√(", R.id.btn_factorial to "!",
            R.id.btn_lparen to "(", R.id.btn_rparen to ")",
            R.id.btn_del to "DEL", R.id.btn_ac to "AC",
            R.id.btn_ans to "Ans", R.id.btn_equals to "="
        )
    }
}

class TritiumWidgetLight : TritiumWidget(R.layout.tritium_widget_light)

class TritiumWidgetDark : TritiumWidget(R.layout.tritium_widget_dark)
