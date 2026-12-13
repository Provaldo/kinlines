package app.circles.circles

import android.os.Build
import android.os.Handler
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import android.util.Base64
import io.flutter.plugin.common.MethodChannel
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import java.util.concurrent.Executors

/**
 * ADR-0024: this install's ECDSA P-256 key for signing usage reports. Made in the Android
 * Keystore (StrongBox when the phone has it): the private key never leaves the secure hardware,
 * is never backed up and is deleted with "Delete all data". Only the public key (SPKI, base64)
 * and signatures (DER, base64) reach Dart. Keystore work runs off the main thread.
 */
object InstallKey {
    private const val ALIAS = "kinlines_usage_install_key"
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    private fun keyStore() = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun spec(strongBox: Boolean) =
        KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_SIGN)
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .apply { if (strongBox && Build.VERSION.SDK_INT >= 28) setIsStrongBoxBacked(true) }
            .build()

    private fun ensureKey(): KeyStore {
        val store = keyStore()
        if (!store.containsAlias(ALIAS)) {
            val generator = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
            try {
                generator.initialize(spec(strongBox = true))
                generator.generateKeyPair()
            } catch (e: StrongBoxUnavailableException) {
                generator.initialize(spec(strongBox = false))
                generator.generateKeyPair()
            }
        }
        return store
    }

    /** The public key, X.509 SubjectPublicKeyInfo DER, base64 (made on first use). */
    private fun publicKey(): String {
        val certificate = ensureKey().getCertificate(ALIAS)
        return Base64.encodeToString(certificate.publicKey.encoded, Base64.NO_WRAP)
    }

    /** SHA256withECDSA over [data], DER-encoded, base64. */
    private fun sign(data: ByteArray): String {
        val key = ensureKey().getKey(ALIAS, null) as PrivateKey
        val signature = Signature.getInstance("SHA256withECDSA").apply {
            initSign(key)
            update(data)
        }
        return Base64.encodeToString(signature.sign(), Base64.NO_WRAP)
    }

    private fun delete() {
        val store = keyStore()
        if (store.containsAlias(ALIAS)) store.deleteEntry(ALIAS)
    }

    /** Handles installKey* calls on `app.circles/device`; false when [method] isn't one. */
    fun handle(method: String, arguments: Any?, result: MethodChannel.Result): Boolean {
        if (method != "installKeyPublic" && method != "installKeySign" && method != "installKeyDelete") {
            return false
        }
        val data = arguments as? ByteArray
        if (method == "installKeySign" && data == null) {
            result.error("bad_args", null, null)
            return true
        }
        val work: () -> Any? = when (method) {
            "installKeyPublic" -> ::publicKey
            "installKeySign" -> fun(): Any? = sign(data!!)
            else -> fun(): Any? {
                delete()
                return null
            }
        }
        worker.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: Exception) {
                // The exception's class only: no data, no key material.
                main.post { result.error("install_key", e.javaClass.simpleName, null) }
            }
        }
        return true
    }
}
