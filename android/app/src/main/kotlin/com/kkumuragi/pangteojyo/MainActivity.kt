package com.kkumuragi.pangteojyo

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    @Suppress("DEPRECATION")
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pangteojyo/haptics")
            .setMethodCallHandler { call, result ->
                if (call.method != "vibrate") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val durationMs = (call.argument<Int>("durationMs") ?: 300).toLong()
                val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
                } else {
                    getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                }
                if (!vibrator.hasVibrator()) {
                    result.error("NO_VIBRATOR", "This device has no vibrator", null)
                    return@setMethodCallHandler
                }
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vibrator.vibrate(
                            VibrationEffect.createWaveform(
                                longArrayOf(0, durationMs, 100, durationMs),
                                intArrayOf(0, VibrationEffect.DEFAULT_AMPLITUDE, 0, 0),
                                -1,
                            ),
                        )
                    } else {
                        vibrator.vibrate(durationMs)
                    }
                    result.success(null)
                } catch (error: SecurityException) {
                    result.error("VIBRATION_DENIED", error.message, null)
                }
            }
    }
}
