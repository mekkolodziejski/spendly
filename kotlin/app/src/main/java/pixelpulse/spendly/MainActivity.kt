package pixelpulse.spendly

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.CompositionLocalProvider
import pixelpulse.spendly.ui.SpendlyTheme
import pixelpulse.spendly.ui.screens.RootScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val store = (application as SpendlyApplication).store
        setContent {
            CompositionLocalProvider(LocalStore provides store) {
                SpendlyTheme {
                    RootScreen()
                }
            }
        }
    }
}
