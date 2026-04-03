package com.chat.chat_agent

import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*

/**
 * Flutter plugin that exposes [AgentAccessibilityService] capabilities to Dart.
 *
 * MethodChannel: com.chat.chat_agent/accessibility
 *  - isAccessibilityEnabled()  → Bool
 *  - openAccessibilitySettings() → ok: Bool (always true)
 *  - executeCommand(command, args) → ok, data, error
 *
 * EventChannel: com.chat.chat_agent/accessibility_events
 *  - Emits String "connected" when service binds, "disconnected" when it unbinds.
 *  - Provides real-time status so the Settings tile updates without polling.
 */
class AccessibilityPlugin(private val activity: MainActivity) {

    companion object {
        const val METHOD_CHANNEL = "com.chat.chat_agent/accessibility"
        const val EVENT_CHANNEL = "com.chat.chat_agent/accessibility_events"

        /** Singleton sink written by [AgentAccessibilityService] callbacks. */
        @Volatile
        private var eventSink: EventChannel.EventSink? = null

        /** Called by [AgentAccessibilityService.onServiceConnected]. */
        fun notifyConnected() {
            Handler(Looper.getMainLooper()).post {
                eventSink?.success("connected")
            }
        }

        /** Called by [AgentAccessibilityService.onUnbind]. */
        fun notifyDisconnected() {
            Handler(Looper.getMainLooper()).post {
                eventSink?.success("disconnected")
            }
        }

        fun register(engine: FlutterEngine, activity: MainActivity) {
            val plugin = AccessibilityPlugin(activity)
            MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(plugin::onMethodCall)
            EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(object : EventChannel.StreamHandler {
                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        eventSink = events
                    }
                    override fun onCancel(arguments: Any?) {
                        eventSink = null
                    }
                })
        }
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    fun dispose() {
        scope.cancel()
    }

    // ── MethodChannel dispatcher ─────────────────────────────────────────────

    private fun onMethodCall(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAccessibilityEnabled" -> result.success(isEnabled())

            "openAccessibilitySettings" -> {
                openSettings()
                result.success(mapOf("ok" to true))
            }

            "executeCommand" -> {
                val command = call.argument<String>("command")
                    ?: return result.success(errorMap("command is required"))
                @Suppress("UNCHECKED_CAST")
                val args = (call.argument<Map<String, Any>>("args") ?: emptyMap<String, Any>())
                executeCommand(command, args, result)
            }

            else -> result.notImplemented()
        }
    }

    // ── Helpers ──────────────────────────────────────────────────────────────

    private fun isEnabled(): Boolean {
        val enabledServices = Settings.Secure.getString(
            activity.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false
        val myService = "${activity.packageName}/${AgentAccessibilityService::class.java.name}"
        return enabledServices.split(':').any { it.equals(myService, ignoreCase = true) }
    }

    private fun openSettings() {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.startActivity(intent)
    }

    private fun errorMap(message: String): Map<String, Any?> =
        mapOf("ok" to false, "data" to null, "error" to message)

    private fun successMap(data: Any? = null): Map<String, Any?> =
        mapOf("ok" to true, "data" to data, "error" to null)

    // ── Command router ───────────────────────────────────────────────────────

    private fun executeCommand(
        command: String,
        args: Map<String, Any>,
        result: MethodChannel.Result,
    ) {
        val service = AgentAccessibilityService.instance
        if (service == null) {
            result.success(errorMap("accessibility_not_enabled"))
            return
        }

        when (command) {

            "screenshot" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                    result.success(errorMap("screenshot requires Android 11 (API 30)"))
                    return
                }
                // Capture screenshot and accessibility tree together so the
                // Python side can choose the best representation without an
                // extra round-trip.  screen_text is always populated; data
                // (base64 JPEG) is populated only on API 30+.
                service.takeScreenshot { b64 ->
                    val screenText = service.getScreenText()
                    if (b64 != null) {
                        result.success(
                            mapOf(
                                "ok" to true,
                                "data" to b64,
                                "screen_text" to screenText,
                                "error" to null,
                            )
                        )
                    } else {
                        // Screenshot failed but we can still return screen text.
                        result.success(
                            mapOf(
                                "ok" to true,
                                "data" to null,
                                "screen_text" to screenText,
                                "error" to null,
                            )
                        )
                    }
                }
            }

            "tap" -> {
                val x = (args["x"] as? Number)?.toFloat()
                    ?: return result.success(errorMap("tap requires x (Number)"))
                val y = (args["y"] as? Number)?.toFloat()
                    ?: return result.success(errorMap("tap requires y (Number)"))
                service.performTap(x, y) { ok ->
                    result.success(if (ok) successMap() else errorMap("gesture dispatch failed"))
                }
            }

            "swipe" -> {
                val fromX = (args["from_x"] as? Number)?.toFloat()
                    ?: return result.success(errorMap("swipe requires from_x"))
                val fromY = (args["from_y"] as? Number)?.toFloat()
                    ?: return result.success(errorMap("swipe requires from_y"))
                val toX = (args["to_x"] as? Number)?.toFloat()
                    ?: return result.success(errorMap("swipe requires to_x"))
                val toY = (args["to_y"] as? Number)?.toFloat()
                    ?: return result.success(errorMap("swipe requires to_y"))
                val durationMs = (args["duration_ms"] as? Number)?.toLong() ?: 500L
                service.performSwipe(fromX, fromY, toX, toY, durationMs) { ok ->
                    result.success(if (ok) successMap() else errorMap("gesture dispatch failed"))
                }
            }

            "type_text" -> {
                val text = args["text"] as? String
                    ?: return result.success(errorMap("type_text requires text (String)"))
                val clearFirst = args["clear_first"] as? Boolean ?: false
                service.typeText(text, clearFirst) { ok ->
                    result.success(if (ok) successMap() else errorMap("ACTION_SET_TEXT failed — no focused input"))
                }
            }

            "press_key" -> {
                val key = args["key"] as? String
                    ?: return result.success(errorMap("press_key requires key (String)"))
                service.pressGlobalAction(key) { ok ->
                    result.success(if (ok) successMap() else errorMap("unknown key: $key"))
                }
            }

            "get_screen_text" -> {
                // Runs on the main thread via the service; no coroutine needed.
                val text = service.getScreenText()
                result.success(successMap(text))
            }

            "find_and_tap" -> {
                val elementText = args["element_text"] as? String
                    ?: return result.success(errorMap("find_and_tap requires element_text (String)"))
                service.findAndTap(elementText) { ok ->
                    result.success(
                        if (ok) successMap()
                        else errorMap("element '$elementText' not found or not clickable")
                    )
                }
            }

            "launch_app" -> {
                val packageName = args["package_name"] as? String
                    ?: return result.success(errorMap("launch_app requires package_name (String)"))
                service.launchApp(packageName) { ok ->
                    result.success(
                        if (ok) successMap()
                        else errorMap("no launcher found for package '$packageName'")
                    )
                }
            }

            else -> result.success(errorMap("unknown command: $command"))
        }
    }
}
