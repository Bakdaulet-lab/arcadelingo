package com.baks.arcadelingo

import android.content.ActivityNotFoundException
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var shareChannel: MethodChannel? = null
    private val phoneTilt by lazy { PhoneTilt(this) }
    private var tiltChannel: EventChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tiltChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, "arcadelingo/phone_tilt")
            .also { it.setStreamHandler(phoneTilt) }
        shareChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, "arcadelingo/daily_word_share"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "shareText") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val grid = call.arguments as? String
                if (grid.isNullOrBlank() || isFinishing) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                val send = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, grid)
                }
                try {
                    startActivity(Intent.createChooser(send, null))
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        phoneTilt.setForeground(true)
    }

    override fun onPause() {
        phoneTilt.setForeground(false)
        super.onPause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        phoneTilt.onCancel(null)
        tiltChannel?.setStreamHandler(null)
        tiltChannel = null
        shareChannel?.setMethodCallHandler(null)
        shareChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
