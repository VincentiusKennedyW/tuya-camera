package com.intynet.cam

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log

import com.thingclips.smart.home.sdk.ThingHomeSdk
import com.thingclips.smart.home.sdk.builder.ThingCameraActivatorBuilder
import com.thingclips.smart.sdk.api.IThingCameraDevActivator
import com.thingclips.smart.sdk.api.IThingSmartCameraActivatorListener
import com.thingclips.smart.sdk.bean.DeviceBean

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class TuyaQrPairing(messenger: BinaryMessenger, private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    companion object {
        private const val TAG = "TuyaQrPairing"
        private const val CHANNEL_METHOD = "com.intynet.cam/tuya_qr"
        private const val CHANNEL_EVENTS = "com.intynet.cam/tuya_qr_events"
    }

    private val methodChannel = MethodChannel(messenger, CHANNEL_METHOD)
    private val eventChannel = EventChannel(messenger, CHANNEL_EVENTS)
    private var eventSink: EventChannel.EventSink? = null
    private var activator: IThingCameraDevActivator? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startQrPairing" -> startQrPairing(call, result)
            "stopQrPairing" -> {
                disposeActivator()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startQrPairing(call: MethodCall, result: MethodChannel.Result) {
        val token = call.argument<String>("token")
        val ssid = call.argument<String>("ssid")
        val password = call.argument<String>("password") ?: ""
        val timeout = (call.argument<Int>("timeout") ?: 120).toLong()

        if (token.isNullOrEmpty()) return result.error("ARGS", "token required", null)
        if (ssid.isNullOrEmpty()) return result.error("ARGS", "ssid required", null)

        disposeActivator()

        try {
            val listener = object : IThingSmartCameraActivatorListener {
                override fun onQRCodeSuccess(qrCode: String?) {
                    Log.i(TAG, "onQRCodeSuccess: ${qrCode?.length} chars")
                    sendEvent(mapOf("type" to "qr", "qr" to (qrCode ?: "")))
                }

                override fun onError(errorCode: String?, errorMsg: String?) {
                    Log.e(TAG, "onError: $errorCode / $errorMsg")
                    sendEvent(mapOf(
                        "type" to "error",
                        "code" to (errorCode ?: ""),
                        "message" to (errorMsg ?: "")
                    ))
                }

                override fun onActiveSuccess(deviceBean: DeviceBean?) {
                    Log.i(TAG, "onActiveSuccess: ${deviceBean?.devId}")
                    sendEvent(mapOf(
                        "type" to "success",
                        "devId" to (deviceBean?.devId ?: ""),
                        "name" to (deviceBean?.name ?: "")
                    ))
                }
            }

            val builder = ThingCameraActivatorBuilder()
                .setContext(context)
                .setToken(token)
                .setSsid(ssid)
                .setPassword(password)
                .setTimeOut(timeout)
                .setListener(listener)

            val act = ThingHomeSdk.getActivatorInstance().newCameraDevActivator(builder)
            activator = act
            act.createQRCode()
            act.start()

            result.success(null)
        } catch (e: Throwable) {
            Log.e(TAG, "startQrPairing failed", e)
            result.error("START_FAILED", e.message ?: e.javaClass.simpleName, null)
        }
    }

    private fun disposeActivator() {
        try { activator?.stop() } catch (_: Throwable) {}
        try { activator?.onDestroy() } catch (_: Throwable) {}
        activator = null
    }

    private fun sendEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            try {
                eventSink?.success(payload)
            } catch (e: Throwable) {
                Log.w(TAG, "eventSink dispatch failed: ${e.message}")
            }
        }
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        eventSink = sink
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun dispose() {
        disposeActivator()
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
    }
}
