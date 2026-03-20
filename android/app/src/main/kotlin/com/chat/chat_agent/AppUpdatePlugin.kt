package com.chat.chat_agent

import android.app.DownloadManager
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import androidx.core.content.getSystemService
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*
import java.io.File

/**
 * Flutter plugin for in-app APK download and installation on Android.
 *
 * MethodChannel: com.chat.chat_agent/app_update
 * - startDownload(url: String, fileName: String) -> downloadId: Double
 * - installApk(downloadId: Double) -> Boolean
 * - canInstallPackages() -> Boolean
 * - requestInstallPermission() -> Boolean
 * - cancelDownload() -> Boolean
 *
 * EventChannel: com.chat.chat_agent/download_progress
 * Emits maps: {type: "progress"|"complete"|"failed", progress: Int, downloadId: Double, error: String}
 */
class AppUpdatePlugin(private val activity: MainActivity) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.chat.chat_agent/app_update"
        const val EVENT_CHANNEL = "com.chat.chat_agent/download_progress"
        private const val PROGRESS_POLL_INTERVAL = 500L

        fun register(engine: FlutterEngine, activity: MainActivity) {
            val plugin = AppUpdatePlugin(activity)
            MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(plugin)
            EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(plugin)
        }
    }

    private var activeDownloadId: Long = -1L
    private var progressJob: Job? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private var eventSink: EventChannel.EventSink? = null

    // ── MethodChannel ────────────────────────────────────────────────────────

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startDownload" -> {
                val url = call.argument<String>("url") ?: run {
                    result.error("INVALID_ARG", "url is required", null)
                    return
                }
                val fileName = call.argument<String>("fileName") ?: run {
                    result.error("INVALID_ARG", "fileName is required", null)
                    return
                }
                startDownload(url, fileName, result)
            }
            "installApk" -> {
                val downloadId = call.argument<Double>("downloadId") ?: run {
                    result.error("INVALID_ARG", "downloadId is required", null)
                    return
                }
                installApk(downloadId, result)
            }
            "canInstallPackages" -> canInstallPackages(result)
            "requestInstallPermission" -> requestInstallPermission(result)
            "cancelDownload" -> cancelDownload(result)
            else -> result.notImplemented()
        }
    }

    // ── EventChannel ─────────────────────────────────────────────────────────

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    // ── Download ─────────────────────────────────────────────────────────────

    private fun startDownload(url: String, fileName: String, result: MethodChannel.Result) {
        cancelActiveDownload()

        // Delete old APK with same name if it exists
        try {
            val target = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                fileName
            )
            if (target.exists()) target.delete()
        } catch (_: Exception) {
        }

        val dm = activity.getSystemService<DownloadManager>()
        if (dm == null) {
            result.error("DM_UNAVAILABLE", "DownloadManager is not available", null)
            return
        }

        val request = DownloadManager.Request(Uri.parse(url)).apply {
            setTitle("App update")
            setDescription("Downloading new version...")
            setMimeType("application/vnd.android.package-archive")
            setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, fileName)
        }

        activeDownloadId = dm.enqueue(request)
        startProgressPolling(activeDownloadId)
        result.success(activeDownloadId.toDouble())
    }

    private fun startProgressPolling(downloadId: Long) {
        progressJob?.cancel()
        progressJob = scope.launch {
            val dm = activity.getSystemService<DownloadManager>() ?: return@launch
            while (isActive) {
                val query = DownloadManager.Query().setFilterById(downloadId)
                val cursor: Cursor? = dm.query(query)

                if (cursor == null || !cursor.moveToFirst()) {
                    cursor?.close()
                    sendEvent(mapOf("type" to "failed", "error" to "Download task lost"))
                    return@launch
                }

                val status = cursor.getInt(
                    cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)
                )

                when (status) {
                    DownloadManager.STATUS_RUNNING, DownloadManager.STATUS_PENDING -> {
                        val total = cursor.getLong(
                            cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)
                        )
                        val downloaded = cursor.getLong(
                            cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR)
                        )
                        val progress = if (total > 0) ((downloaded * 100) / total).toInt() else -1
                        sendEvent(mapOf(
                            "type" to "progress",
                            "progress" to progress,
                            "downloadId" to downloadId.toDouble()
                        ))
                    }

                    DownloadManager.STATUS_SUCCESSFUL -> {
                        cursor.close()
                        sendEvent(mapOf(
                            "type" to "progress",
                            "progress" to 100,
                            "downloadId" to downloadId.toDouble()
                        ))
                        sendEvent(mapOf(
                            "type" to "complete",
                            "downloadId" to downloadId.toDouble()
                        ))
                        return@launch
                    }

                    DownloadManager.STATUS_FAILED -> {
                        val reason = cursor.getInt(
                            cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON)
                        )
                        cursor.close()
                        sendEvent(mapOf(
                            "type" to "failed",
                            "error" to "Download failed (reason: $reason)",
                            "downloadId" to downloadId.toDouble()
                        ))
                        return@launch
                    }
                }
                cursor.close()
                delay(PROGRESS_POLL_INTERVAL)
            }
        }
    }

    // ── Install ──────────────────────────────────────────────────────────────

    private fun installApk(downloadId: Double, result: MethodChannel.Result) {
        val dm = activity.getSystemService<DownloadManager>()
        if (dm == null) {
            result.error("DM_UNAVAILABLE", "DownloadManager is not available", null)
            return
        }

        val uri = dm.getUriForDownloadedFile(downloadId.toLong())
        if (uri == null) {
            result.error("FILE_NOT_FOUND", "Cannot get URI for downloadId=$downloadId", null)
            return
        }

        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        activity.startActivity(intent)
        result.success(true)
    }

    // ── Permissions ──────────────────────────────────────────────────────────

    private fun canInstallPackages(result: MethodChannel.Result) {
        val can = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            activity.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
        result.success(can)
    }

    private fun requestInstallPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
        }
        result.success(true)
    }

    // ── Cancel ───────────────────────────────────────────────────────────────

    private fun cancelDownload(result: MethodChannel.Result) {
        cancelActiveDownload()
        result.success(true)
    }

    private fun cancelActiveDownload() {
        progressJob?.cancel()
        progressJob = null
        if (activeDownloadId != -1L) {
            activity.getSystemService<DownloadManager>()?.remove(activeDownloadId)
            activeDownloadId = -1L
        }
    }

    // ── Helpers ──────────────────────────────────────────────────────────────

    private fun sendEvent(event: Map<String, Any>) {
        scope.launch(Dispatchers.Main) {
            eventSink?.success(event)
        }
    }

    fun dispose() {
        cancelActiveDownload()
        scope.cancel()
    }
}
