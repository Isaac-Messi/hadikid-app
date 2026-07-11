package com.hadikid.app

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        val splashScreen = installSplashScreen()
        splashScreen.setKeepOnScreenCondition { keepSplashScreenVisible }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PHONE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "dial" -> {
                    val phone = call.argument<String>("phone")
                    result.success(launchDialer(phone))
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onFlutterUiDisplayed() {
        keepSplashScreenVisible = false
        super.onFlutterUiDisplayed()
    }

    private fun launchDialer(phone: String?): Boolean {
        if (phone.isNullOrBlank()) return false

        return try {
            val intent = Intent(Intent.ACTION_DIAL).apply {
                data = Uri.parse("tel:$phone")
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    companion object {
        private const val PHONE_CHANNEL = "com.hadikid.app/phone"

        @JvmField
        var keepSplashScreenVisible = true
    }
}
