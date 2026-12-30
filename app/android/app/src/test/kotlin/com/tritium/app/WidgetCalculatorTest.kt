package com.tritium.app

import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Test

/** The expected values are those of the Dart engine, except where noted. */
class WidgetCalculatorTest {
    private fun check(vararg cases: Pair<String, String>) {
        for ((input, expected) in cases) {
            assertEquals(input, expected, WidgetCalculator.evaluate(input))
        }
    }

    @Test
    fun arithmetic() = check(
        "0.1+0.2" to "0.3", "1÷3" to "0.333333333333", "1÷3×3" to "1", ".5+5." to "5.5",
        "5-3+2" to "4", "2+3×4" to "14", "10-2-3" to "5", "0-0" to "0"
    )

    @Test
    fun signs() = check(
        "5-(-3)" to "8", "5--3" to "8", "5×-3" to "-15", "+5" to "5", "-2^2" to "-4",
        "2^-1" to "0.5", "2^-2^2" to "0.0625", "-3!" to "-6"
    )

    @Test
    fun precedence() = check(
        "2^3^2" to "512", "2^3!" to "64", "3!!" to "720", "6÷2(3)" to "1", "2(3)^2" to "18",
        "(2)(3)" to "6", "(3)4" to "12", "3!2" to "12", "2(3)!" to "12"
    )

    @Test
    fun roots() = check(
        "√(9)" to "3", "√9" to "3", "√(9" to "3", "√√16" to "2", "√4^2" to "4",
        "√4!" to "4.89897948557", "(-8)^(1÷3)" to "-2", "2^0.5" to "1.41421356237",
        "2√(9)" to "6" // The app reads this as the second root of 9.
    )

    @Test
    fun largeAndSmall() = check(
        "10^15" to "1e+15", "10^-7" to "1e-7", "123456789012345" to "123456789012345",
        "170!" to "7.25741561531e+306", "1e+20×2" to "2e+20", "1÷10^6" to "0.000001"
    )

    @Test
    fun errors() {
        val invalid = listOf(
            "1÷0", "0÷0", "1÷(1÷0)", "√(-4)", "(-4)^0.5", "0^-1", "171!", "2.5!", "(-3)!",
            "10^400", "1.2.3", "2+", "()", ")", "2)", "×2", ".", "Error", "", "1e", "1e+400"
        )
        check(*invalid.map { it to WidgetCalculator.ERROR }.toTypedArray())
    }

    @Test
    fun resultsDoNotDependOnTheLocale() {
        val before = Locale.getDefault()
        try {
            Locale.setDefault(Locale.GERMANY)
            check("5÷2" to "2.5", "20!÷7" to "3.4755742974e+17")
        } finally {
            Locale.setDefault(before)
        }
    }

    @Test
    fun answerIsInserted() {
        assertEquals("5", WidgetCalculator.insertAnswer("", "5"))
        assertEquals("2+5", WidgetCalculator.insertAnswer("2+", "5"))
        assertEquals("2(5)", WidgetCalculator.insertAnswer("2", "5"))
        assertEquals("(-3)", WidgetCalculator.insertAnswer("", "-3"))
        assertEquals("(1e+20)", WidgetCalculator.insertAnswer("", "1e+20"))
        assertEquals("2+", WidgetCalculator.insertAnswer("2+", WidgetCalculator.ERROR))
    }

    @Test
    fun deleteRemovesOneKeyPress() {
        assertEquals("2+", WidgetCalculator.deleteLast("2+√("))
        assertEquals("2", WidgetCalculator.deleteLast("2("))
        assertEquals("", WidgetCalculator.deleteLast("7"))
        assertEquals("", WidgetCalculator.deleteLast(""))
    }
}
