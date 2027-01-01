package krd.ahmed.keyboard

import android.content.Context
import android.content.SharedPreferences
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** What the keyboard remembers. Typed text is never kept. */
class Prefs(context: Context) {
    private val store: SharedPreferences = context.getSharedPreferences("keyboard", Context.MODE_PRIVATE)

    var from: String
        get() = store.getString("from", null)?.takeIf { c -> LANGUAGES.any { it.code == c } } ?: "bad"
        set(value) = store.edit().putString("from", value).apply()

    var to: String
        get() = store.getString("to", null)?.takeIf { c -> LANGUAGES.any { it.code == c } } ?: "en"
        set(value) = store.edit().putString("to", value).apply()

    var agreed: Boolean
        get() = store.getBoolean("agreed", false)
        set(value) = store.edit().putBoolean("agreed", value).apply()

    fun layoutFor(code: String): String? {
        val chosen = store.getString("keyboard-$code", null)
        if (chosen != null && chosen in LAYOUTS) return chosen
        if (code == "ckb") return "sor"
        return LANGUAGES.first { it.code == code }.layout.takeIf { it in LAYOUTS }
    }

    fun setLayout(code: String, layout: String) = store.edit().putString("keyboard-$code", layout).apply()

    /** The Claude key, kept encrypted with a secret that never leaves the phone. */
    var apiKey: String?
        get() = try {
            store.getString("key", null)?.let { saved ->
                val (iv, data) = saved.split(":").map { Base64.decode(it, Base64.NO_WRAP) }
                val cipher = Cipher.getInstance(CIPHER)
                cipher.init(Cipher.DECRYPT_MODE, secret(), GCMParameterSpec(128, iv))
                String(cipher.doFinal(data), Charsets.UTF_8)
            }
        } catch (e: Exception) {
            null
        }
        set(value) {
            if (value.isNullOrBlank()) {
                store.edit().remove("key").apply()
                return
            }
            val cipher = Cipher.getInstance(CIPHER)
            cipher.init(Cipher.ENCRYPT_MODE, secret())
            val data = cipher.doFinal(value.trim().toByteArray(Charsets.UTF_8))
            val text = listOf(cipher.iv, data).joinToString(":") { Base64.encodeToString(it, Base64.NO_WRAP) }
            store.edit().putString("key", text).apply()
        }

    private fun secret(): SecretKey {
        val keys = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (keys.getKey(NAME, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(
            KeyGenParameterSpec.Builder(NAME, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build()
        )
        return generator.generateKey()
    }

    private companion object {
        const val CIPHER = "AES/GCM/NoPadding"
        const val NAME = "claude-key"
    }
}
