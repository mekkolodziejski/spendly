package pixelpulse.spendly.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.util.Locale

class AmountParserTest {
    @Test
    fun `parses US format`() {
        assertEquals(1234L, AmountParser.parseCents("12.34", Locale.US))
        assertEquals(123456L, AmountParser.parseCents("1,234.56", Locale.US))
    }

    @Test
    fun `parses comma-decimal locales`() {
        assertEquals(1234L, AmountParser.parseCents("12,34", Locale.GERMANY))
        assertEquals(123456L, AmountParser.parseCents("1.234,56", Locale.GERMANY))
    }

    @Test
    fun `strips non-breaking spaces`() {
        assertEquals(123400L, AmountParser.parseCents("12\u00A034", Locale.US))
        assertEquals(1234L, AmountParser.parseCents("12,34\u00A0", Locale.GERMANY))
    }

    @Test
    fun `rejects empty and invalid`() {
        assertNull(AmountParser.parseCents("", Locale.US))
        assertNull(AmountParser.parseCents("abc", Locale.US))
    }
}
