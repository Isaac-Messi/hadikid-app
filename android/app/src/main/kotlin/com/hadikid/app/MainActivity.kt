package com.hadikid.app

import android.os.Bundle
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        val splashScreen = installSplashScreen()
        splashScreen.setKeepOnScreenCondition { keepSplashScreenVisible }
        super.onCreate(savedInstanceState)
    }

    override fun onFlutterUiDisplayed() {
        keepSplashScreenVisible = false
        super.onFlutterUiDisplayed()
    }

    companion object {
        @JvmField
        var keepSplashScreenVisible = true
    }
}
