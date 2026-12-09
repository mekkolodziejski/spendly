package pixelpulse.spendly.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import pixelpulse.spendly.domain.TransactionType
import java.time.LocalDate

class SpendlyStoreTest {
    private lateinit var persistence: MemoryStorePersistence
    private lateinit var store: SpendlyStore

    @Before
    fun setUp() {
        persistence = MemoryStorePersistence()
        store = SpendlyStore(persistence)
    }

    @Test
    fun `seeds sample data on first launch`() {
        val data = store.data.value
        assertTrue(data.categories.isNotEmpty())
        assertTrue(data.transactions.isNotEmpty())
        assertTrue(data.budgets.isNotEmpty())
        assertNotNull(store.overallBudget)
    }

    @Test
    fun `seeding happens only once`() {
        val count = store.data.value.transactions.size
        val reloaded = SpendlyStore(persistence)
        assertEquals(count, reloaded.data.value.transactions.size)
    }

    @Test
    fun `add update and delete transactions`() {
        val transaction = Transaction(
            amountCents = 1234,
            type = TransactionType.EXPENSE,
            currencyCode = "USD",
            description = "Test",
            date = LocalDate.now(),
        )
        store.addTransaction(transaction)
        assertEquals(1234L, store.data.value.transactions.last().amountCents)

        store.updateTransaction(transaction.copy(amountCents = 5678))
        assertEquals(5678L, store.data.value.transactions.first { it.id == transaction.id }.amountCents)

        store.deleteTransaction(transaction.id)
        assertTrue(store.data.value.transactions.none { it.id == transaction.id })
    }

    @Test
    fun `system categories cannot be deleted`() {
        val system = store.data.value.categories.first { it.isSystem }
        assertEquals(CategoryDeletionResult.SYSTEM_PROTECTED, store.deleteCategory(system.id))
    }

    @Test
    fun `categories in use cannot be deleted`() {
        val custom = Category(name = "UsedCat", iconName = "circle", colorHex = "#123456",
            type = TransactionType.EXPENSE)
        store.addCategory(custom)
        store.addTransaction(
            Transaction(
                amountCents = 100,
                type = TransactionType.EXPENSE,
                currencyCode = "USD",
                description = "Uses category",
                date = LocalDate.now(),
                categoryId = custom.id,
            )
        )
        assertEquals(CategoryDeletionResult.IN_USE, store.deleteCategory(custom.id))
    }

    @Test
    fun `unused custom category can be deleted`() {
        val custom = Category(name = "Custom", iconName = "circle", colorHex = "#123456",
            type = TransactionType.EXPENSE)
        store.addCategory(custom)
        assertEquals(CategoryDeletionResult.DELETED, store.deleteCategory(custom.id))
        assertNull(store.categoryById(custom.id))
    }

    @Test
    fun `budget CRUD`() {
        val budget = Budget(monthlyLimitCents = 50_000)
        store.addBudget(budget)
        assertTrue(store.data.value.budgets.any { it.id == budget.id })
        store.deleteBudget(budget.id)
        assertTrue(store.data.value.budgets.none { it.id == budget.id })
    }

    @Test
    fun `settings persist`() {
        store.setCurrencyCode("EUR")
        store.setMonthStartDay(15)
        val reloaded = SpendlyStore(persistence)
        assertEquals("EUR", reloaded.data.value.settings.currencyCode)
        assertEquals(15, reloaded.data.value.settings.monthStartDay)
    }

    @Test
    fun `month start day is clamped`() {
        store.setMonthStartDay(99)
        assertEquals(28, store.data.value.settings.monthStartDay)
    }

    @Test
    fun `reset restores demo data`() {
        store.addTransaction(
            Transaction(
                amountCents = 1,
                type = TransactionType.EXPENSE,
                currencyCode = "USD",
                description = "Extra",
                date = LocalDate.now(),
            )
        )
        store.resetDemoData()
        assertTrue(store.data.value.transactions.none { it.description == "Extra" })
        assertTrue(store.data.value.transactions.isNotEmpty())
    }

    @Test
    fun `import merges without duplicates`() {
        val countBefore = store.data.value.transactions.size
        val parsed = ImportExport.parse(store.exportBackup())!!
        val summary = store.importBackup(parsed)
        assertEquals(0, summary.transactions)
        assertEquals(0, summary.categories)
        assertEquals(countBefore, store.data.value.transactions.size)
    }
}

class ImportExportTest {
    @Test
    fun `null categoryID decodes as overall budget`() {
        val json = org.json.JSONObject(
            """{"id":"b1","monthlyLimit":"10.00","categoryID":null}"""
        )
        val budget = Budget.fromJson(json)!!
        assertTrue(budget.isOverall)
    }

    @Test
    fun `null notes decode as absent`() {
        val json = org.json.JSONObject(
            """{"id":"t1","amount":"1.00","type":"EXPENSE","currencyCode":"USD",
               "description":"x","date":"2026-01-01","notes":null,"categoryID":null}"""
        )
        val transaction = Transaction.fromJson(json)!!
        org.junit.Assert.assertNull(transaction.notes)
        org.junit.Assert.assertNull(transaction.categoryId)
    }

    @Test
    fun `rejects foreign documents`() {
        assertNull(ImportExport.parse(org.json.JSONObject("""{"format":"other"}""")))
        assertNull(ImportExport.parse(org.json.JSONObject("""{"format":"spendly.backup","version":99}""")))
    }

    @Test
    fun `parses valid backup`() {
        val document = org.json.JSONObject().apply {
            put("format", "spendly.backup")
            put("version", 1)
            put("transactions", org.json.JSONArray())
            put("categories", org.json.JSONArray())
            put("budgets", org.json.JSONArray())
        }
        val parsed = ImportExport.parse(document)
        assertNotNull(parsed)
        assertTrue(parsed!!.warnings.isEmpty())
    }
}

class CSVExporterTest {
    @Test
    fun `escapes fields with commas and quotes`() {
        assertEquals("\"a,b\"", CSVExporter.escape("a,b"))
        assertEquals("\"say \"\"hi\"\"\"", CSVExporter.escape("say \"hi\""))
        assertEquals("plain", CSVExporter.escape("plain"))
    }

    @Test
    fun `exports header and rows`() {
        val transaction = Transaction(
            amountCents = 1234,
            type = TransactionType.EXPENSE,
            currencyCode = "USD",
            description = "Coffee, late",
            date = LocalDate.of(2026, 1, 5),
        )
        val csv = CSVExporter.export(listOf(transaction), emptyList())
        val lines = csv.split("\n")
        assertEquals(CSVExporter.HEADER, lines[0])
        assertEquals(2, lines.size)
        assertTrue(lines[1].contains("\"Coffee, late\""))
        assertTrue(lines[1].contains("12.34"))
    }
}
