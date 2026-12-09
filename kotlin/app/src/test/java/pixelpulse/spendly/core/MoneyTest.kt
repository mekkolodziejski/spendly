package pixelpulse.spendly.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class MoneyTest {
    @Test
    fun `parses whole numbers`() {
        assertEquals(1200L, Money.centsFromDecimalString("12"))
        assertEquals(0L, Money.centsFromDecimalString("0"))
    }

    @Test
    fun `parses decimal amounts`() {
        assertEquals(1234L, Money.centsFromDecimalString("12.34"))
        assertEquals(105L, Money.centsFromDecimalString("1.05"))
        assertEquals(100L, Money.centsFromDecimalString("1.0"))
    }

    @Test
    fun `parses negative amounts`() {
        assertEquals(-1234L, Money.centsFromDecimalString("-12.34"))
    }

    @Test
    fun `rounds half up on third decimal digit`() {
        assertEquals(1235L, Money.centsFromDecimalString("12.345"))
        assertEquals(1234L, Money.centsFromDecimalString("12.344"))
        assertEquals(124L, Money.centsFromDecimalString("1.235"))
    }

    @Test
    fun `rejects malformed input`() {
        assertNull(Money.centsFromDecimalString(""))
        assertNull(Money.centsFromDecimalString("abc"))
        assertNull(Money.centsFromDecimalString("12.34.56"))
        assertNull(Money.centsFromDecimalString("--5"))
    }

    @Test
    fun `formats cents as decimal string`() {
        assertEquals("12.34", Money.decimalStringFromCents(1234))
        assertEquals("1.05", Money.decimalStringFromCents(105))
        assertEquals("0.00", Money.decimalStringFromCents(0))
        assertEquals("-12.34", Money.decimalStringFromCents(-1234))
    }

    @Test
    fun `round trip preserves value`() {
        for (cents in listOf(0L, 1L, 99L, 100L, 123456789L)) {
            assertEquals(cents, Money.centsFromDecimalString(Money.decimalStringFromCents(cents)))
        }
    }
}
