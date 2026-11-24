package app.circles.circles

import android.content.Context
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // ADR-0018: the SIM / network country (ISO code only) for phone numbers.
        // No permission needed; no number or carrier name leaves this method.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.circles/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "simCountry" -> result.success(simCountry())
                    else -> result.notImplemented()
                }
            }
    }

    private fun simCountry(): String? {
        val telephony = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return null
        val iso = telephony.simCountryIso?.takeIf { it.length == 2 }
            ?: telephony.networkCountryIso?.takeIf { it.length == 2 }
        return iso?.uppercase()
    }
}
