package com.chat.chat_agent

import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter plugin that exposes [FloatingOverlayService] controls to Dart.
 *
 * MethodChannel: com.chat.chat_agent/overlay
 *
 * Methods:
 *  - isOverlaySupported()                              → Bool
 *  - openOverlayPermissionSettings()                   → void
 *  - showOverlay()                                     → void
 *  - hideOverlay()                                     → void
 *  - updateStatus(text: String)                        → void
 *  - updateOutput(text: String)                        → void
 *  - showAuthRequest(toolName, description, riskLevel) → void
 *  - showCompletion(status, summary)                   → void
 *
 * EventChannel: com.chat.chat_agent/overlay_events
 *
 * Emits Map payloads:
 *  - {"type": "auth_response", "approved": Boolean}  (from overlay auth buttons)
 */
class OverlayPlugin(private val activity: MainActivity) {

    companion object {
        const val METHOD_CHANNEL = "com.chat.chat_agent/overlay"
        const val EVENT_CHANNEL = "com.chat.chat_agent/overlay_events"

        fun register(engine: FlutterEngine, activity: MainActivity): OverlayPlugin {
            val plugin = OverlayPlugin(activity)
            MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(plugin::onMethodCall)
            EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(plugin.eventStreamHandler)
            return plugin
        }
    }

    // ── EventChannel sink for pushing auth responses to Dart ─────────────────

    private var eventSink: EventChannel.EventSink? = null

    val eventStreamHandler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
            eventSink = events
            // Wire up the auth-response callback in FloatingOverlayService so
            // button taps in the overlay forward results to the Dart stream.
            FloatingOverlayService.authResponseCallback = { approved ->
                activity.runOnUiThread {
                    eventSink?.success(mapOf("type" to "auth_response", "approved" to approved))
                }
            }
        }

        override fun onCancel(arguments: Any?) {
            eventSink = null
            FloatingOverlayService.authResponseCallback = null
        }
    }

    // ── MethodChannel handler ─────────────────────────────────────────────────

    private fun onMethodCall(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "isOverlaySupported" -> result.success(canDrawOverlays())

            "openOverlayPermissionSettings" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        android.net.Uri.parse("package:${activity.packageName}"),
                    ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                    activity.startActivity(intent)
                }
                result.success(null)
            }

            "showOverlay" -> {
                if (canDrawOverlays()) {
                    startOverlayService()
                }
                result.success(null)
            }

            "hideOverlay" -> {
                stopOverlayService()
                result.success(null)
            }

            "updateStatus" -> {
                val text = call.argument<String>("text") ?: ""
                val service = FloatingOverlayService.instance
                if (service != null) {
                    service.mainHandler.post { service.updateStatus(text) }
                } else {
                    sendCommandIntent(FloatingOverlayService.CMD_UPDATE_STATUS, text)
                }
                result.success(null)
            }

            "updateOutput" -> {
                val text = call.argument<String>("text") ?: ""
                val service = FloatingOverlayService.instance
                if (service != null) {
                    service.mainHandler.post { service.appendOutput(text) }
                } else {
                    sendCommandIntent(FloatingOverlayService.CMD_UPDATE_OUTPUT, text)
                }
                result.success(null)
            }

            "showAuthRequest" -> {
                val toolName = call.argument<String>("toolName") ?: ""
                val description = call.argument<String>("description") ?: ""
                val riskLevel = call.argument<String>("riskLevel") ?: "medium"
                val service = FloatingOverlayService.instance
                if (service != null) {
                    service.mainHandler.post {
                        service.showAuthPanel(toolName, description, riskLevel)
                    }
                } else {
                    // Service not running — start it first then show auth panel.
                    if (canDrawOverlays()) startOverlayService()
                    val intent = Intent(activity, FloatingOverlayService::class.java).apply {
                        putExtra(FloatingOverlayService.EXTRA_COMMAND, FloatingOverlayService.CMD_SHOW_AUTH)
                        putExtra(FloatingOverlayService.EXTRA_TOOL_NAME, toolName)
                        putExtra(FloatingOverlayService.EXTRA_DESCRIPTION, description)
                        putExtra(FloatingOverlayService.EXTRA_RISK_LEVEL, riskLevel)
                    }
                    startServiceCompat(intent)
                }
                result.success(null)
            }

            "showCompletion" -> {
                val status = call.argument<String>("status") ?: "completed"
                val summary = call.argument<String>("summary") ?: ""
                val service = FloatingOverlayService.instance
                if (service != null) {
                    service.mainHandler.post {
                        service.showCompletionPanel(status, summary)
                    }
                } else {
                    // Service not running — nothing to show completion on.
                    result.success(null)
                    return
                }
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun canDrawOverlays(): Boolean =
        FloatingOverlayService.canDrawOverlays(activity)

    private fun startOverlayService() {
        val intent = Intent(activity, FloatingOverlayService::class.java)
        startServiceCompat(intent)
    }

    private fun stopOverlayService() {
        activity.stopService(Intent(activity, FloatingOverlayService::class.java))
    }

    private fun startServiceCompat(intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            activity.startForegroundService(intent)
        } else {
            activity.startService(intent)
        }
    }

    private fun sendCommandIntent(command: String, text: String) {
        val intent = Intent(activity, FloatingOverlayService::class.java).apply {
            putExtra(FloatingOverlayService.EXTRA_COMMAND, command)
            putExtra(FloatingOverlayService.EXTRA_TEXT, text)
        }
        startServiceCompat(intent)
    }

    fun dispose() {
        eventSink = null
        FloatingOverlayService.authResponseCallback = null
    }
}
