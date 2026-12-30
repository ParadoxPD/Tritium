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
 * Home-screen widget for quick Length, Weight and Temperature conversions.
 *
 * Each placed widget remembers its category, units, input and one favorite
 * conversion in shared preferences.
 */
class UnitConverterWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, widgetIds: IntArray) {
        for (id in widgetIds) draw(context, manager, id)
    }

    override fun onDeleted(context: Context, widgetIds: IntArray) {
        for (id in widgetIds) saved(context, id).edit().clear().apply()
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action != ACTION_TAP) return
        val command = intent.getStringExtra(EXTRA_CMD) ?: return
        val id = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID
        )
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return
        handle(saved(context, id), command)
        draw(context, AppWidgetManager.getInstance(context), id)
    }

    private fun handle(prefs: SharedPreferences, command: String) {
        val categories = UnitConverterCore.Category.values()
        var catIndex = prefs.getInt(KEY_CAT, 0).coerceIn(0, categories.lastIndex)
        var units = categories[catIndex].units
        var fromIdx = prefs.getInt(KEY_FROM, 0).coerceIn(0, units.lastIndex)
        var toIdx = prefs.getInt(KEY_TO, 1).coerceIn(0, units.lastIndex)
        var input = prefs.getString(KEY_INPUT, "1") ?: "1"

        val edit = prefs.edit()
        when (command) {
            "CAT" -> {
                catIndex = (catIndex + 1) % categories.size
                fromIdx = 0
                toIdx = 1
            }
            "FROM" -> fromIdx = (fromIdx + 1) % units.size
            "TO" -> toIdx = (toIdx + 1) % units.size
            "SWAP" -> {
                val tmp = fromIdx
                fromIdx = toIdx
                toIdx = tmp
            }
            "FAV" -> {
                val favCat = prefs.getInt(KEY_FAV_CAT, -1)
                if (favCat == catIndex &&
                    prefs.getInt(KEY_FAV_FROM, -1) == fromIdx &&
                    prefs.getInt(KEY_FAV_TO, -1) == toIdx
                ) {
                    // Already on the favorite: clear it.
                    edit.remove(KEY_FAV_CAT).remove(KEY_FAV_FROM).remove(KEY_FAV_TO)
                } else if (favCat in categories.indices) {
                    // Jump to the saved favorite.
                    catIndex = favCat
                    units = categories[catIndex].units
                    fromIdx = prefs.getInt(KEY_FAV_FROM, 0).coerceIn(0, units.lastIndex)
                    toIdx = prefs.getInt(KEY_FAV_TO, 1).coerceIn(0, units.lastIndex)
                } else {
                    // Save the current pair as the favorite.
                    edit.putInt(KEY_FAV_CAT, catIndex)
                        .putInt(KEY_FAV_FROM, fromIdx)
                        .putInt(KEY_FAV_TO, toIdx)
                }
            }
            "AC" -> input = "0"
            "DEL" -> input = input.dropLast(1).ifEmpty { "0" }
            "." -> if (!input.contains(".")) input += "."
            else -> {
                val next = if (input == "0") command else input + command
                if (next.length <= 12) input = next
            }
        }
        edit.putInt(KEY_CAT, catIndex)
            .putInt(KEY_FROM, fromIdx)
            .putInt(KEY_TO, toIdx)
            .putString(KEY_INPUT, input)
            .apply()
    }

    private fun draw(context: Context, manager: AppWidgetManager, id: Int) {
        val prefs = saved(context, id)
        val categories = UnitConverterCore.Category.values()
        val category = categories[prefs.getInt(KEY_CAT, 0).coerceIn(0, categories.lastIndex)]
        val units = category.units
        val from = units[prefs.getInt(KEY_FROM, 0).coerceIn(0, units.lastIndex)]
        val to = units[prefs.getInt(KEY_TO, 1).coerceIn(0, units.lastIndex)]
        val input = prefs.getString(KEY_INPUT, "1") ?: "1"
        val output = UnitConverterCore.convertText(category, input, from, to)

        val views = RemoteViews(context.packageName, R.layout.tritium_unit_widget)
        views.setTextViewText(R.id.unit_category, category.label)
        views.setTextViewText(R.id.unit_from, from)
        views.setTextViewText(R.id.unit_to, to)
        views.setTextViewText(R.id.unit_input, input)
        views.setTextViewText(R.id.unit_output, output)
        for ((viewId, cmd) in BUTTONS) {
            views.setOnClickPendingIntent(viewId, tapIntent(context, id, cmd))
        }
        manager.updateAppWidget(id, views)
    }

    private fun tapIntent(context: Context, id: Int, cmd: String): PendingIntent {
        val intent = Intent(context, UnitConverterWidget::class.java)
            .setAction(ACTION_TAP)
            .setData(Uri.fromParts("tritium-unit", "$id/$cmd", null))
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            .putExtra(EXTRA_CMD, cmd)
        return PendingIntent.getBroadcast(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun saved(context: Context, id: Int): SharedPreferences =
        context.getSharedPreferences("TritiumUnitWidget_$id", Context.MODE_PRIVATE)

    private companion object {
        const val ACTION_TAP = "com.tritium.app.UNIT_WIDGET_TAP"
        const val EXTRA_CMD = "cmd"
        const val KEY_CAT = "cat"
        const val KEY_FROM = "from"
        const val KEY_TO = "to"
        const val KEY_INPUT = "input"
        const val KEY_FAV_CAT = "fav_cat"
        const val KEY_FAV_FROM = "fav_from"
        const val KEY_FAV_TO = "fav_to"

        val BUTTONS = listOf(
            R.id.unit_category to "CAT",
            R.id.unit_from to "FROM",
            R.id.unit_to to "TO",
            R.id.unit_swap to "SWAP",
            R.id.unit_fav to "FAV",
            R.id.unit_0 to "0", R.id.unit_1 to "1", R.id.unit_2 to "2",
            R.id.unit_3 to "3", R.id.unit_4 to "4", R.id.unit_5 to "5",
            R.id.unit_6 to "6", R.id.unit_7 to "7", R.id.unit_8 to "8",
            R.id.unit_9 to "9", R.id.unit_dot to ".", R.id.unit_del to "DEL",
            R.id.unit_ac to "AC",
        )
    }
}
