package app.circles.circles

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.telephony.TelephonyManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: local_auth's BiometricPrompt needs a FragmentActivity (ADR-0020).
class MainActivity : FlutterFragmentActivity() {
    private var incoming: MethodChannel? = null

    /// A .vcf opened before Dart asked for it (cold start).
    private var pendingCard: String? = null
    private var dartReady = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // ADR-0018: the SIM / network country (ISO code only) for phone numbers.
        // No permission needed; no number or carrier name leaves this method.
        MethodChannel(messenger, "app.circles/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "simCountry" -> result.success(simCountry())
                    // ADR-0020 / F-012: hide the content in recent apps.
                    "setHideInRecents" -> {
                        setHideInRecents(call.arguments == true)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // ADR-0019 / F-015: .vcf files other apps open with Circles. Only the
        // file's text goes to Dart; nothing is logged or sent anywhere.
        incoming = MethodChannel(messenger, "app.circles/incoming").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "initial" -> {
                        dartReady = true
                        result.success(pendingCard)
                        pendingCard = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
        receive(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        receive(intent)
    }

    private fun receive(intent: Intent?) {
        val text = cardText(intent) ?: return
        if (dartReady) {
            incoming?.invokeMethod("received", text)
        } else {
            pendingCard = text
        }
    }

    private fun cardText(intent: Intent?): String? {
        if (intent == null) return null
        val uri: Uri? = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND ->
                if (Build.VERSION.SDK_INT >= 33) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(Intent.EXTRA_STREAM)
                }
            else -> return null
        }
        if (uri == null) {
            return intent.getStringExtra(Intent.EXTRA_TEXT)?.takeIf { it.contains("BEGIN:VCARD") }
        }
        return try {
            contentResolver.openInputStream(uri)?.use { stream ->
                // A contact file is small; cap what we read.
                stream.readNBytesCompat(MAX_CARD_BYTES).toString(Charsets.UTF_8)
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun java.io.InputStream.readNBytesCompat(max: Int): ByteArray {
        val buffer = java.io.ByteArrayOutputStream()
        val chunk = ByteArray(8192)
        while (buffer.size() < max) {
            val n = read(chunk, 0, minOf(chunk.size, max - buffer.size()))
            if (n < 0) break
            buffer.write(chunk, 0, n)
        }
        return buffer.toByteArray()
    }

    /// Android 13+: only the recent-apps preview is hidden (screenshots still
    /// work). Older versions: FLAG_SECURE, which also blocks screenshots.
    private fun setHideInRecents(hide: Boolean) {
        if (Build.VERSION.SDK_INT >= 33) {
            setRecentsScreenshotEnabled(!hide)
        } else if (hide) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private fun simCountry(): String? {
        val telephony = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return null
        val iso = telephony.simCountryIso?.takeIf { it.length == 2 }
            ?: telephony.networkCountryIso?.takeIf { it.length == 2 }
        return iso?.uppercase()
    }

    companion object {
        private const val MAX_CARD_BYTES = 1_000_000
    }
}
