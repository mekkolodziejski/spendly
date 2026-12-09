package pixelpulse.spendly

import android.app.Application
import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.runtime.staticCompositionLocalOf
import pixelpulse.spendly.data.FileStorePersistence
import pixelpulse.spendly.data.SpendlyStore

class SpendlyApplication : Application() {
    lateinit var store: SpendlyStore
        private set

    override fun onCreate() {
        super.onCreate()
        store = SpendlyStore(FileStorePersistence(this))
    }
}

val LocalStore = staticCompositionLocalOf<SpendlyStore> {
    error("SpendlyStore not provided")
}

@Composable
fun rememberStore(): SpendlyStore = LocalStore.current

val Context.spendlyStore: SpendlyStore
    get() = (applicationContext as SpendlyApplication).store
