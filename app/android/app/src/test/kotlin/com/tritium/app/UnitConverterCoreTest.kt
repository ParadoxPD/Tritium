package com.tritium.app

import com.tritium.app.UnitConverterCore.Category
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class UnitConverterCoreTest {
    @Test
    fun lengthConversions() {
        assertEquals("100", UnitConverterCore.convertText(Category.LENGTH, "1", "m", "cm"))
        assertEquals("1000", UnitConverterCore.convertText(Category.LENGTH, "1", "km", "m"))
        assertEquals("12", UnitConverterCore.convertText(Category.LENGTH, "1", "ft", "in"))
        assertEquals("1.609344", UnitConverterCore.convertText(Category.LENGTH, "1", "mi", "km"))
    }

    @Test
    fun weightConversions() {
        assertEquals("1000", UnitConverterCore.convertText(Category.WEIGHT, "1", "kg", "g"))
        assertEquals("16", UnitConverterCore.convertText(Category.WEIGHT, "1", "lb", "oz"))
    }

    @Test
    fun temperatureConversions() {
        assertEquals("32", UnitConverterCore.convertText(Category.TEMPERATURE, "0", "°C", "°F"))
        assertEquals("212", UnitConverterCore.convertText(Category.TEMPERATURE, "100", "°C", "°F"))
        assertEquals("273.15", UnitConverterCore.convertText(Category.TEMPERATURE, "0", "°C", "K"))
        assertEquals("-40", UnitConverterCore.convertText(Category.TEMPERATURE, "-40", "°F", "°C"))
    }

    @Test
    fun editsTheInput() {
        fun type(vararg keys: String) = keys.fold("0", UnitConverterCore::edit)
        assertEquals("40", type("4", "0"))
        assertEquals("-40", type("4", "0", "±"))
        assertEquals("-5", type("±", "5"))
        assertEquals("5", type("5", "±", "±"))
        assertEquals("0.5", type(".", "5", "."))
        assertEquals("0", type("7", "±", "DEL"))
        assertEquals("0", type("7", "8", "AC"))
        assertEquals(12, type(*Array(20) { "9" }).length)
    }

    @Test
    fun formatsExtremeValues() {
        assertEquals("0", UnitConverterCore.format(-0.0))
        assertEquals("1e-6", UnitConverterCore.format(0.000001))
        assertEquals("1.5e+15", UnitConverterCore.format(1.5e15))
        assertEquals("Error", UnitConverterCore.format(Double.POSITIVE_INFINITY))
        assertEquals("0", UnitConverterCore.convertText(Category.LENGTH, "x", "m", "km"))
        assertEquals("Error", UnitConverterCore.convertText(Category.LENGTH, "1", "m", "x"))
    }

    @Test
    fun rejectsUnknownUnitsAndNonFinite() {
        assertThrows(IllegalArgumentException::class.java) {
            UnitConverterCore.convert(Category.LENGTH, 1.0, "parsec", "m")
        }
        assertThrows(IllegalArgumentException::class.java) {
            UnitConverterCore.convert(Category.WEIGHT, Double.NaN, "kg", "g")
        }
    }
}
