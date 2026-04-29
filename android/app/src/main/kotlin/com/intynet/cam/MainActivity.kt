package com.intynet.cam

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var qrPairing: TuyaQrPairing? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        qrPairing = TuyaQrPairing(flutterEngine.dartExecutor.binaryMessenger, applicationContext)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        qrPairing?.dispose()
        qrPairing = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
