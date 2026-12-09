package pixelpulse.spendly.data

import android.content.Context
import org.json.JSONObject
import java.io.File

/** Abstraction over the JSON file backing the store, so tests can inject memory. */
interface StorePersistence {
    fun read(): JSONObject?
    fun write(data: JSONObject)
}

class FileStorePersistence(context: Context) : StorePersistence {
    private val file = File(context.filesDir, "spendly.json")

    override fun read(): JSONObject? {
        if (!file.exists()) return null
        return runCatching { JSONObject(file.readText()) }.getOrNull()
    }

    override fun write(data: JSONObject) {
        file.writeText(data.toString())
    }
}

class MemoryStorePersistence : StorePersistence {
    private var data: JSONObject? = null

    override fun read(): JSONObject? = data

    override fun write(data: JSONObject) {
        this.data = data
    }
}
