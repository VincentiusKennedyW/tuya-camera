package com.intynet.cam

import android.app.Application
import com.facebook.drawee.backends.pipeline.Fresco
import io.flutter.app.FlutterApplication

class MainApplication : FlutterApplication() {
    override fun onCreate() {
        super.onCreate()
        Fresco.initialize(this)
    }
}
