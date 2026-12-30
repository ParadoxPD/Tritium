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
    fun rejectsUnknownUnitsAndNonFinite() {
        assertThrows(IllegalArgumentException::class.java) {
            UnitConverterCore.convert(Category.LENGTH, 1.0, "parsec", "m")
        }
        assertThrows(IllegalArgumentException::class.java) {
            UnitConverterCore.convert(Category.WEIGHT, Double.NaN, "kg", "g")
        }
    }
}
