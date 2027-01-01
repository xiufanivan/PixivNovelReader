package com.perol.pixez

import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import android.view.WindowManager
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val screenChannel = "pixiv_novel_reader/screen"
    private var channel: MethodChannel? = null
    private var volumeKeyPageTurnEnabled = false

    override fun onCreate(savedInstanceState: Bundle?) {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { splashScreenView -> splashScreenView.remove() }
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, screenChannel)
        channel = methodChannel
        methodChannel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "setVolumeKeyPageTurn" -> {
                        volumeKeyPageTurnEnabled = call.arguments as? Boolean ?: false
                        result.success(null)
                    }
                    "keepScreenOn" -> {
                        val enable = call.arguments as? Boolean ?: false
                        if (enable) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(null)
                    }
                    "setWindowBrightness" -> {
                        val value = (call.arguments as? Number)?.toDouble() ?: -1.0
                        runOnUiThread {
                            val attrs = window.attributes
                            attrs.screenBrightness = if (value < 0) {
                                WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                            } else {
                                value.toFloat().coerceIn(0.01f, 1f)
                            }
                            window.attributes = attrs
                        }
                        result.success(null)
                    }
                    "getBatteryLevel" -> {
                        try {
                            val bm = getSystemService(BATTERY_SERVICE) as BatteryManager
                            result.success(bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY))
                        } catch (e: Exception) {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (volumeKeyPageTurnEnabled) {
            when (event.keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP, KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                        channel?.invokeMethod(
                            if (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP) "volumeUp" else "volumeDown",
                            null
                        )
                    }
                    return true
                }
            }
        }
        return super.dispatchKeyEvent(event)
    }
}
