package com.chat.chat_agent

import android.app.PictureInPictureParams
import android.content.pm.PackageManager
import android.os.Build
import android.util.Rational
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter plugin for Picture-in-Picture (PiP) support.
 *
 * MethodChannel: `com.chat.chat_agent/pip`
 *
 * Methods:
 *  - `enterPipMode`      → enters PiP (returns true on success)
 *  - `isPipSupported`    → true when the device supports PiP (API 26+)
 *
 * EventChannel: `com.chat.chat_agent/pip_events`
 *
 *  Emits a Boolean whenever the PiP mode state changes.
 *  Call [onPipModeChanged] from [MainActivity.onPictureInPictureModeChanged].
 */
class PipPlugin(private val activity: MainActivity) {

    companion object {
        private const val METHOD_CHANNEL = "com.chat.chat_agent/pip"
        private const val EVENT_CHANNEL = "com.chat.chat_agent/pip_events"

        fun register(engine: FlutterEngine, activity: MainActivity): PipPlugin {
            val plugin = PipPlugin(activity)
            MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(plugin::onMethodCall)
            EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(plugin.eventStreamHandler)
            return plugin
        }
    }

    private var eventSink: EventChannel.EventSink? = null

    private val eventStreamHandler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
            eventSink = events
        }

        override fun onCancel(arguments: Any?) {
            eventSink = null
        }
    }

    // ── MethodChannel dispatcher ─────────────────────────────────────────────

    private fun onMethodCall(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "enterPipMode" -> result.success(enterPipMode())
            "isPipSupported" -> result.success(isPipSupported())
            else -> result.notImplemented()
        }
    }

    // ── PiP logic ────────────────────────────────────────────────────────────

    private fun isPipSupported(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return activity.packageManager
            .hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
    }

    private fun enterPipMode(): Boolean {
        if (!isPipSupported()) return false
        return try {
            val params = PictureInPictureParams.Builder()
                .setAspectRatio(Rational(9, 16))
                .build()
            activity.enterPictureInPictureMode(params)
            true
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Called by [MainActivity.onPictureInPictureModeChanged] to relay the
     * event to the Dart side via EventChannel.
     */
    fun onPipModeChanged(isInPipMode: Boolean) {
        eventSink?.success(isInPipMode)
    }

    fun dispose() {
        eventSink = null
    }
}
