package com.tritium.app

import java.math.BigDecimal
import java.math.MathContext
import kotlin.math.abs

/**
 * Common unit conversions for the home-screen unit converter widget.
 *
 * Covers Length, Weight and Temperature, with formatting that matches the app.
 */
object UnitConverterCore {
    private const val MAX_INPUT = 12

    enum class Category(val label: String, val units: List<String>) {
        LENGTH("Length", listOf("m", "km", "cm", "mm", "ft", "in", "yd", "mi")),
        WEIGHT("Weight", listOf("kg", "g", "mg", "lb", "oz")),
        TEMPERATURE("Temp", listOf("°C", "°F", "K")),
    }

    private val lengthInMeters = mapOf(
        "mm" to 0.001,
        "cm" to 0.01,
        "m" to 1.0,
        "km" to 1000.0,
        "in" to 0.0254,
        "ft" to 0.3048,
        "yd" to 0.9144,
        "mi" to 1609.344,
    )

    private val weightInKg = mapOf(
        "mg" to 0.000001,
        "g" to 0.001,
        "kg" to 1.0,
        "lb" to 0.45359237,
        "oz" to 0.028349523125,
    )

    fun convert(category: Category, value: Double, from: String, to: String): Double {
        if (!value.isFinite()) throw IllegalArgumentException("Value must be finite")
        return when (category) {
            Category.LENGTH -> {
                val f = lengthInMeters[from] ?: throw IllegalArgumentException("Unknown unit: $from")
                val t = lengthInMeters[to] ?: throw IllegalArgumentException("Unknown unit: $to")
                value * f / t
            }
            Category.WEIGHT -> {
                val f = weightInKg[from] ?: throw IllegalArgumentException("Unknown unit: $from")
                val t = weightInKg[to] ?: throw IllegalArgumentException("Unknown unit: $to")
                value * f / t
            }
            Category.TEMPERATURE -> {
                val c = when (from) {
                    "°C" -> value
                    "°F" -> (value - 32.0) * 5.0 / 9.0
                    "K" -> value - 273.15
                    else -> throw IllegalArgumentException("Unknown unit: $from")
                }
                when (to) {
                    "°C" -> c
                    "°F" -> c * 9.0 / 5.0 + 32.0
                    "K" -> c + 273.15
                    else -> throw IllegalArgumentException("Unknown unit: $to")
                }
            }
        }
    }

    fun convertText(category: Category, input: String, from: String, to: String): String {
        val value = input.toDoubleOrNull() ?: return "0"
        return try {
            format(convert(category, value, from, to))
        } catch (_: IllegalArgumentException) {
            "Error"
        }
    }

    /** [input] after a press of [key]: a digit, `.`, `±`, `DEL` or `AC`. */
    fun edit(input: String, key: String): String = when (key) {
        "AC" -> "0"
        "DEL" -> input.dropLast(1).let { if (it.isEmpty() || it == "-") "0" else it }
        "±" -> if (input.startsWith("-")) input.drop(1) else "-$input"
        "." -> if ("." in input) input else "$input."
        else -> when {
            input == "0" -> key
            input == "-0" -> "-$key"
            input.length < MAX_INPUT -> input + key
            else -> input
        }
    }

    fun format(value: Double): String {
        if (!value.isFinite()) return "Error"
        if (value == 0.0) return "0"
        val size = abs(value)
        if (size < 1e12 && value % 1.0 == 0.0) return value.toLong().toString()
        val rounded = BigDecimal(value).round(MathContext(8)).stripTrailingZeros()
        if (size < 1e12 && size >= 1e-4) return rounded.toPlainString()
        val exponent = rounded.precision() - rounded.scale() - 1
        val mantissa = rounded.scaleByPowerOfTen(-exponent).toPlainString()
        return "${mantissa}e${if (exponent < 0) "" else "+"}$exponent"
    }
}
