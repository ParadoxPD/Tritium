package com.tritium.app

import java.math.BigDecimal
import java.math.MathContext
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.roundToLong
import kotlin.math.sqrt

/**
 * The calculator behind the home-screen widgets.
 *
 * A widget runs without the Flutter engine, so it cannot use the Dart one. This
 * small version covers the keys of the widget with the same precedence as the
 * app: `-2^2` is -4, `2^3^2` is 512 and `6÷2(3)` is 1. It knows no complex
 * numbers, and a number before `√` multiplies it.
 */
object WidgetCalculator {
    const val ERROR = "Error"

    /** The result of [expression] as text, or [ERROR]. */
    fun evaluate(expression: String): String =
        try {
            format(Parser(expression).parse())
        } catch (e: ArithmeticException) {
            ERROR
        } catch (e: NumberFormatException) {
            ERROR
        }

    /** [input] after inserting the result [answer], kept apart from its neighbours. */
    fun insertAnswer(input: String, answer: String): String =
        when {
            answer == ERROR -> input
            answer.any { it == '-' || it == 'e' } || input.lastOrNull().isPartOfNumber() ->
                "$input($answer)"
            else -> input + answer
        }

    /** [input] without its last key press. */
    fun deleteLast(input: String): String =
        if (input.endsWith("√(")) input.dropLast(2) else input.dropLast(1)

    private fun Char?.isPartOfNumber() = this != null && (this in '0'..'9' || this == '.')

    /** Twelve significant digits, like the app; never depends on the locale. */
    private fun format(value: Double): String {
        if (value == 0.0) return "0" // Also for -0.0.
        val size = abs(value)
        if (size < 1e15 && value % 1.0 == 0.0) return value.toLong().toString()
        val rounded = BigDecimal(value).round(MathContext(12)).stripTrailingZeros()
        if (size < 1e15 && size >= 1e-6) return rounded.toPlainString()
        val exponent = rounded.precision() - rounded.scale() - 1
        val mantissa = rounded.scaleByPowerOfTen(-exponent).toPlainString()
        return "${mantissa}e${if (exponent < 0) "" else "+"}$exponent"
    }

    /**
     * Recursive descent, one function per precedence level, lowest first.
     * Throws an [ArithmeticException] for bad syntax and undefined results.
     */
    private class Parser(private val text: String) {
        private var pos = 0

        fun parse(): Double {
            val value = sum()
            if (pos < text.length) fail()
            return value
        }

        private fun sum(): Double {
            var value = product()
            while (true) {
                value = when {
                    accept('+') -> value + product()
                    accept('-') -> value - product()
                    else -> return finite(value)
                }
            }
        }

        private fun product(): Double {
            var value = juxtaposition()
            while (true) {
                value = when {
                    accept('×') -> value * juxtaposition()
                    accept('÷') -> finite(value / juxtaposition())
                    else -> return finite(value)
                }
            }
        }

        /** Multiplication without a sign, as in `2(3)`. */
        private fun juxtaposition(): Double {
            var value = signed()
            while (peek().let { it.isPartOfNumber() || it == '(' || it == '√' }) value *= power()
            return value
        }

        private fun signed(): Double =
            when {
                accept('-') -> -signed()
                accept('+') -> signed()
                else -> power()
            }

        private fun power(): Double {
            val base = root()
            if (!accept('^')) return base
            val exponent = signed() // Right associative, and allows 2^-1.
            if (base < 0 && exponent % 1.0 != 0.0) {
                // Odd roots of negative numbers are real: (-8)^(1÷3) = -2.
                val index = 1 / exponent
                val isOddRoot = abs(index - index.roundToLong()) < 1e-9 &&
                    index.roundToLong() % 2 != 0L
                if (isOddRoot) return -finite((-base).pow(exponent))
            }
            return finite(base.pow(exponent))
        }

        private fun root(): Double = if (accept('√')) finite(sqrt(root())) else postfix()

        private fun postfix(): Double {
            var value = primary()
            while (accept('!')) value = factorial(value)
            return value
        }

        private fun primary(): Double {
            if (!accept('(')) return number()
            val value = sum()
            // Open parentheses are closed at the end of the input.
            if (!accept(')') && pos < text.length) fail()
            return value
        }

        private fun number(): Double {
            val start = pos
            while (peek().isPartOfNumber()) pos++
            if (pos > start && accept('e')) { // Only an inserted result has one.
                if (!accept('-')) accept('+')
                while (peek().isPartOfNumber()) pos++
            }
            return finite(text.substring(start, pos).toDouble())
        }

        private fun factorial(value: Double): Double {
            // 170! is the largest one a double can hold.
            if (value < 0 || value > 170 || value % 1.0 != 0.0) fail()
            var result = 1.0
            for (i in 2..value.toInt()) result *= i
            return result
        }

        private fun peek(): Char? = text.getOrNull(pos)

        private fun accept(char: Char): Boolean {
            if (peek() != char) return false
            pos++
            return true
        }

        private fun finite(value: Double): Double = if (value.isFinite()) value else fail()

        private fun fail(): Nothing = throw ArithmeticException("Cannot evaluate $text")
    }
}
