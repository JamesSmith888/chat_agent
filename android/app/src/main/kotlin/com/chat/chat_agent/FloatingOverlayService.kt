package com.chat.chat_agent

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.app.NotificationCompat

/**
 * Foreground service that renders an always-on-top floating overlay while the
 * AI Agent controls other apps via AccessibilityService.
 *
 * The overlay has two display modes controlled by [OverlayPlugin]:
 *
 *  COLLAPSED (default)
 *   A small circular icon (64 dp) anchored to the right edge of the screen.
 *   It is draggable and shows a rotating progress indicator while the agent
 *   is working.  Tapping it expands to the EXPANDED mode.
 *
 *  EXPANDED
 *   A semi-transparent panel (~320 × 400 dp) that shows:
 *   - Current action label ("Executing: tap")
 *   - A scrolling text view with the latest agent output (last 800 chars)
 *   - A "Back to App" button that brings the host activity to the foreground
 *   - A collapse button to return to the COLLAPSED mode
 *
 * The service runs as a foreground service with a low-priority notification
 * ("Agent running…") to prevent the OS from killing the process while the
 * agent is executing commands in another app.  This indirectly keeps the
 * AccessibilityService alive on most devices.
 *
 * Lifecycle:
 *  - Start via [OverlayPlugin.showOverlay] → startForegroundService(intent)
 *  - Stop via [OverlayPlugin.hideOverlay] → stopService(intent)
 *  - Always stopped when the chat session ends (chat_notifier finally block)
 */
class FloatingOverlayService : Service() {

    companion object {
        private const val TAG = "FloatingOverlay"

        // Static reference used by OverlayPlugin to update content without
        // restarting the service.
        @Volatile
        var instance: FloatingOverlayService? = null
            private set

        const val NOTIFICATION_CHANNEL_ID = "agent_overlay"
        const val NOTIFICATION_ID = 7001

        // Intent extras
        const val EXTRA_COMMAND = "command"
        const val CMD_UPDATE_STATUS = "update_status"
        const val CMD_UPDATE_OUTPUT = "update_output"
        const val CMD_SHOW_AUTH = "show_auth"
        const val CMD_SHOW_COMPLETION = "show_completion"
        const val EXTRA_TEXT = "text"
        const val EXTRA_TOOL_NAME = "tool_name"
        const val EXTRA_DESCRIPTION = "description"
        const val EXTRA_RISK_LEVEL = "risk_level"
        const val EXTRA_STATUS = "status"
        const val EXTRA_SUMMARY = "summary"

        /** dp → px conversion helper. */
        private fun dp(context: Context, value: Int): Int =
            (value * context.resources.displayMetrics.density).toInt()

        /** Returns true when the SYSTEM_ALERT_WINDOW permission is granted. */
        fun canDrawOverlays(context: Context): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                    Settings.canDrawOverlays(context)

        // Auth-response callback — invoked from button clicks, forwarded to
        // OverlayPlugin via the EventChannel.
        var authResponseCallback: ((Boolean) -> Unit)? = null
    }

    val mainHandler = Handler(Looper.getMainLooper())
    private var windowManager: WindowManager? = null

    // ── View hierarchy ────────────────────────────────────────────────────────

    /** Root container added to WindowManager. */
    private var rootView: FrameLayout? = null

    /** Collapsed icon view. */
    private var iconView: FrameLayout? = null
    private var collapsedStatusLabel: TextView? = null
    private var collapsedIconDot: View? = null

    /** Expanded panel. */
    private var panelView: FrameLayout? = null
    private var statusLabel: TextView? = null
    private var outputView: TextView? = null
    private var outputScroll: ScrollView? = null

    /** Authorization-request panel (shown when agent pauses for user approval). */
    private var authPanelView: FrameLayout? = null
    private var authToolLabel: TextView? = null
    private var authDescLabel: TextView? = null
    private var authRiskLabel: TextView? = null

    /** Task-completion panel (shown when the agent turn ends). */
    private var completionPanelView: FrameLayout? = null
    private var completionStatusLabel: TextView? = null
    private var completionSummaryLabel: TextView? = null

    // ── State ─────────────────────────────────────────────────────────────────

    private var isExpanded = false
    private var currentOutput = StringBuilder()
    private val maxOutputChars = 800

    // Auto-dismiss runnable posted when completion panel is shown.
    private var autoDismissRunnable: Runnable? = null

    // Layout params for the root window (updated on drag).
    private lateinit var windowParams: WindowManager.LayoutParams

    // ── Lifecycle ─────────────────────────────────────────────────────────────

    override fun onCreate() {
        super.onCreate()
        instance = this
        Log.d(TAG, "onCreate: starting foreground service")
        startForegroundWithNotification()
        if (canDrawOverlays(this)) {
            createOverlayViews()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.getStringExtra(EXTRA_COMMAND)) {
            CMD_UPDATE_STATUS -> {
                val text = intent.getStringExtra(EXTRA_TEXT) ?: return START_STICKY
                mainHandler.post { updateStatus(text) }
            }
            CMD_UPDATE_OUTPUT -> {
                val text = intent.getStringExtra(EXTRA_TEXT) ?: return START_STICKY
                mainHandler.post { appendOutput(text) }
            }
            CMD_SHOW_AUTH -> {
                val toolName = intent.getStringExtra(EXTRA_TOOL_NAME) ?: ""
                val description = intent.getStringExtra(EXTRA_DESCRIPTION) ?: ""
                val riskLevel = intent.getStringExtra(EXTRA_RISK_LEVEL) ?: "medium"
                mainHandler.post { showAuthPanel(toolName, description, riskLevel) }
            }
            CMD_SHOW_COMPLETION -> {
                val status = intent.getStringExtra(EXTRA_STATUS) ?: "completed"
                val summary = intent.getStringExtra(EXTRA_SUMMARY) ?: ""
                mainHandler.post { showCompletionPanel(status, summary) }
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        Log.d(TAG, "onDestroy: service stopping")
        cancelAutoDismiss()
        instance = null
        removeOverlayViews()
        super.onDestroy()
    }

    /** Do NOT stop the service when the host task is removed from recents.
     *  Foreground services should survive task removal so the overlay stays
     *  visible while the agent controls other apps. */
    override fun onTaskRemoved(rootIntent: Intent?) {
        Log.d(TAG, "onTaskRemoved: keeping service alive")
        // Intentionally do not call stopSelf() here.
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // ── Foreground notification ───────────────────────────────────────────────

    private fun startForegroundWithNotification() {
        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                "AI Agent",
                NotificationManager.IMPORTANCE_MIN,
            ).apply {
                description = "Shows agent status while it controls other apps"
                setShowBadge(false)
            }
            nm.createNotificationChannel(channel)
        }

        val tapIntent = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(
                this, 0, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        val notification: Notification = NotificationCompat.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle("AI Agent 运行中")
            .setContentText("Agent 正在自动执行任务…")
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setOngoing(true)
            .setContentIntent(tapIntent)
            .build()

        startForeground(NOTIFICATION_ID, notification)
    }

    // ── Overlay view construction ─────────────────────────────────────────────

    private fun createOverlayViews() {
        val wm = getSystemService(WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE

        // Root frame: starts small (collapsed pill size), expands on demand.
        windowParams = WindowManager.LayoutParams(
            dp(this, 130),
            dp(this, 36),
            overlayType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.END
            x = dp(this@FloatingOverlayService, 8)
            y = dp(this@FloatingOverlayService, 200)
        }

        val root = FrameLayout(this)
        rootView = root

        // ── Collapsed pill (icon + status text) ───────────────────────────────
        val pill = FrameLayout(this).apply {
            setBackgroundColor(0xCC1976D2.toInt())  // Material blue, semi-transparent
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                dp(this@FloatingOverlayService, 36),
            ).apply { gravity = Gravity.CENTER }
            setPadding(
                dp(this@FloatingOverlayService, 8),
                dp(this@FloatingOverlayService, 4),
                dp(this@FloatingOverlayService, 8),
                dp(this@FloatingOverlayService, 4),
            )
        }

        val dot = View(this).apply {
            val size = dp(this@FloatingOverlayService, 8)
            background = android.graphics.drawable.GradientDrawable().apply {
                shape = android.graphics.drawable.GradientDrawable.OVAL
                setColor(Color.WHITE)
                setSize(size, size)
            }
            layoutParams = FrameLayout.LayoutParams(size, size).apply {
                gravity = Gravity.START or Gravity.CENTER_VERTICAL
            }
            contentDescription = "AI Agent overlay — tap to expand"
        }
        collapsedIconDot = dot
        pill.addView(dot)

        val pillLabel = TextView(this).apply {
            setTextColor(Color.WHITE)
            textSize = 11f
            maxLines = 1
            ellipsize = android.text.TextUtils.TruncateAt.END
            text = "AI 执行中…"
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                gravity = Gravity.CENTER_VERTICAL
                marginStart = dp(this@FloatingOverlayService, 14)
            }
        }
        collapsedStatusLabel = pillLabel
        pill.addView(pillLabel)

        iconView = pill
        root.addView(pill)

        // ── Expanded panel ────────────────────────────────────────────────────
        val panel = buildExpandedPanel()
        panelView = panel
        panel.visibility = View.GONE
        root.addView(panel)

        // ── Authorization panel ───────────────────────────────────────────────
        val authPanel = buildAuthPanel()
        authPanelView = authPanel
        authPanel.visibility = View.GONE
        root.addView(authPanel)

        // ── Completion panel ──────────────────────────────────────────────────
        val completionPanel = buildCompletionPanel()
        completionPanelView = completionPanel
        completionPanel.visibility = View.GONE
        root.addView(completionPanel)

        // ── Drag handling ─────────────────────────────────────────────────────
        var startRawX = 0f
        var startRawY = 0f
        var startParamX = 0
        var startParamY = 0
        var moved = false

        root.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    startRawX = event.rawX
                    startRawY = event.rawY
                    startParamX = windowParams.x
                    startParamY = windowParams.y
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - startRawX
                    val dy = event.rawY - startRawY
                    if (Math.abs(dx) > 8 || Math.abs(dy) > 8) {
                        moved = true
                        windowParams.x = (startParamX - dx).toInt()
                        windowParams.y = (startParamY + dy).toInt()
                        windowManager?.updateViewLayout(root, windowParams)
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) toggleExpanded()
                    true
                }
                else -> false
            }
        }

        wm.addView(root, windowParams)
    }

    private fun buildExpandedPanel(): FrameLayout {
        val panel = FrameLayout(this).apply {
            setBackgroundColor(0xE6212121.toInt())  // dark, 90% opaque
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 280),
                dp(this@FloatingOverlayService, 180),
            )
        }

        // Status label
        val status = TextView(this).apply {
            setTextColor(Color.WHITE)
            textSize = 13f
            setPadding(
                dp(this@FloatingOverlayService, 12),
                dp(this@FloatingOverlayService, 10),
                dp(this@FloatingOverlayService, 12),
                dp(this@FloatingOverlayService, 2),
            )
            text = "AI Agent 执行中…"
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = 0 }
        }
        statusLabel = status
        panel.addView(status)

        // Scrollable output
        val scroll = ScrollView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                dp(this@FloatingOverlayService, 96),
            ).apply { topMargin = dp(this@FloatingOverlayService, 36) }
        }
        outputScroll = scroll

        val output = TextView(this).apply {
            setTextColor(0xFFB0BEC5.toInt())
            textSize = 11f
            setPadding(
                dp(this@FloatingOverlayService, 12),
                dp(this@FloatingOverlayService, 2),
                dp(this@FloatingOverlayService, 12),
                dp(this@FloatingOverlayService, 2),
            )
            text = ""
        }
        outputView = output
        scroll.addView(output)
        panel.addView(scroll)

        // Button row (collapse | back to app)
        val btnRow = FrameLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                dp(this@FloatingOverlayService, 40),
            ).apply { topMargin = dp(this@FloatingOverlayService, 138) }
        }

        val collapseBtn = TextView(this).apply {
            text = "收起"
            setTextColor(0xFF90CAF9.toInt())
            textSize = 13f
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 80),
                FrameLayout.LayoutParams.MATCH_PARENT,
            ).apply { gravity = Gravity.START }
            setOnClickListener { toggleExpanded() }
        }

        val backBtn = TextView(this).apply {
            text = "返回App"
            setTextColor(0xFF90CAF9.toInt())
            textSize = 13f
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 100),
                FrameLayout.LayoutParams.MATCH_PARENT,
            ).apply { gravity = Gravity.END }
            setOnClickListener { bringAppToForeground() }
        }

        btnRow.addView(collapseBtn)
        btnRow.addView(backBtn)
        panel.addView(btnRow)

        return panel
    }

    /** Build the authorization-request panel shown when the agent pauses for
     *  user approval while in another app. */
    private fun buildAuthPanel(): FrameLayout {
        val panel = FrameLayout(this).apply {
            setBackgroundColor(0xEE1A237E.toInt())  // dark indigo, 93% opaque
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 280),
                dp(this@FloatingOverlayService, 240),
            )
        }

        // Title
        val titleLabel = TextView(this).apply {
            text = "⚠ 需要授权"
            setTextColor(Color.WHITE)
            textSize = 14f
            setTypeface(null, android.graphics.Typeface.BOLD)
            setPadding(
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 4),
            )
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            )
        }
        panel.addView(titleLabel)

        // Tool name
        val toolLabel = TextView(this).apply {
            setTextColor(0xFFB3E5FC.toInt())
            textSize = 12f
            setPadding(
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 44),
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 2),
            )
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            )
        }
        authToolLabel = toolLabel
        panel.addView(toolLabel)

        // Description
        val descLabel = TextView(this).apply {
            setTextColor(0xFFCFD8DC.toInt())
            textSize = 11f
            maxLines = 3
            setPadding(
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 72),
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 2),
            )
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            )
        }
        authDescLabel = descLabel
        panel.addView(descLabel)

        // Risk badge
        val riskLabel = TextView(this).apply {
            setTextColor(0xFFFFCC02.toInt())
            textSize = 10f
            setPadding(
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 148),
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 2),
            )
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            )
        }
        authRiskLabel = riskLabel
        panel.addView(riskLabel)

        // Button row: Deny | Approve
        val btnRow = FrameLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                dp(this@FloatingOverlayService, 48),
            ).apply { topMargin = dp(this@FloatingOverlayService, 190) }
        }

        val denyBtn = TextView(this).apply {
            text = "拒绝"
            setTextColor(0xFFEF9A9A.toInt())
            textSize = 13f
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 100),
                FrameLayout.LayoutParams.MATCH_PARENT,
            ).apply { gravity = Gravity.START }
            setOnClickListener {
                authResponseCallback?.invoke(false)
                // Revert to collapsed icon after response
                mainHandler.post { switchToCollapsed() }
            }
        }

        val approveBtn = TextView(this).apply {
            text = "批准"
            setTextColor(0xFF81C784.toInt())
            textSize = 13f
            gravity = Gravity.CENTER
            setTypeface(null, android.graphics.Typeface.BOLD)
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 100),
                FrameLayout.LayoutParams.MATCH_PARENT,
            ).apply { gravity = Gravity.END }
            setOnClickListener {
                authResponseCallback?.invoke(true)
                mainHandler.post { switchToCollapsed() }
            }
        }

        btnRow.addView(denyBtn)
        btnRow.addView(approveBtn)
        panel.addView(btnRow)

        return panel
    }

    /** Build the task-completion panel displayed after the agent turn ends. */
    private fun buildCompletionPanel(): FrameLayout {
        val panel = FrameLayout(this).apply {
            setBackgroundColor(0xEE1B5E20.toInt())  // dark green, 93% opaque
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 280),
                dp(this@FloatingOverlayService, 140),
            )
        }

        val statusText = TextView(this).apply {
            setTextColor(Color.WHITE)
            textSize = 15f
            setTypeface(null, android.graphics.Typeface.BOLD)
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 20),
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 4),
            )
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            )
        }
        completionStatusLabel = statusText
        panel.addView(statusText)

        val summaryText = TextView(this).apply {
            setTextColor(0xFFA5D6A7.toInt())
            textSize = 11f
            gravity = Gravity.CENTER_HORIZONTAL
            maxLines = 2
            setPadding(
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 60),
                dp(this@FloatingOverlayService, 14),
                dp(this@FloatingOverlayService, 4),
            )
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
            )
        }
        completionSummaryLabel = summaryText
        panel.addView(summaryText)

        val closeBtn = TextView(this).apply {
            text = "关闭"
            setTextColor(0xFF80CBC4.toInt())
            textSize = 13f
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                dp(this@FloatingOverlayService, 80),
                dp(this@FloatingOverlayService, 36),
            ).apply {
                gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
                bottomMargin = dp(this@FloatingOverlayService, 8)
            }
            setOnClickListener {
                cancelAutoDismiss()
                stopSelf()
            }
        }
        panel.addView(closeBtn)

        return panel
    }

    private fun removeOverlayViews() {
        mainHandler.post {
            rootView?.let { view ->
                try {
                    windowManager?.removeView(view)
                } catch (_: Exception) {}
            }
            rootView = null
        }
    }

    // ── Public update methods (called via OverlayPlugin on the main thread) ───

    /**
     * Temporarily hide or restore the overlay root view.
     * Used by [AgentAccessibilityService.takeScreenshot] to prevent the
     * overlay from appearing in captured bitmaps.
     *
     * Must be called on or posted to the main thread.
     */
    fun setOverlayVisible(visible: Boolean) {
        mainHandler.post {
            rootView?.visibility = if (visible) View.VISIBLE else View.INVISIBLE
        }
    }

    fun updateStatus(text: String) {
        if (rootView == null) return  // guard: view may not be initialised yet
        statusLabel?.text = text
        // Mirror status to the collapsed pill so it's visible without expanding.
        collapsedStatusLabel?.text = text
    }

    fun appendOutput(text: String) {
        if (rootView == null) return  // guard: view may not be initialised yet
        currentOutput.append(text)
        // Keep only the last maxOutputChars to prevent unbounded growth.
        if (currentOutput.length > maxOutputChars) {
            currentOutput.delete(0, currentOutput.length - maxOutputChars)
        }
        outputView?.text = currentOutput.toString()
        // Auto-scroll to bottom.
        outputScroll?.post { outputScroll?.fullScroll(ScrollView.FOCUS_DOWN) }
    }

    /** Show the authorization-request panel with tool details. */
    fun showAuthPanel(toolName: String, description: String, riskLevel: String) {
        if (rootView == null) return
        cancelAutoDismiss()
        isExpanded = false

        authToolLabel?.text = "工具：$toolName"
        authDescLabel?.text = description.take(120)
        val riskText = when (riskLevel) {
            "high" -> "⚠ 风险级别：高"
            "low" -> "风险级别：低"
            else -> "风险级别：中"
        }
        authRiskLabel?.text = riskText

        iconView?.visibility = View.GONE
        panelView?.visibility = View.GONE
        completionPanelView?.visibility = View.GONE
        authPanelView?.visibility = View.VISIBLE

        // Make panel focusable so buttons are tappable
        windowParams.flags = windowParams.flags and
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE.inv()
        windowParams.width = dp(this, 280)
        windowParams.height = dp(this, 240)
        runCatching { windowManager?.updateViewLayout(rootView, windowParams) }
    }

    /** Show the task-completion panel and auto-dismiss after [delayMs]. */
    fun showCompletionPanel(status: String, summary: String, delayMs: Long = 5000L) {
        if (rootView == null) return
        cancelAutoDismiss()
        isExpanded = false

        val (icon, bgColor) = when (status) {
            "error" -> Pair("✗ 执行出错", 0xEE4E342E.toInt())   // dark brown
            "interrupted" -> Pair("⚠ 任务中断", 0xEE4A148C.toInt()) // dark purple
            else -> Pair("✓ 任务完成", 0xEE1B5E20.toInt())           // dark green
        }
        completionPanelView?.setBackgroundColor(bgColor)
        completionStatusLabel?.text = icon
        completionSummaryLabel?.text = summary.take(80)

        iconView?.visibility = View.GONE
        panelView?.visibility = View.GONE
        authPanelView?.visibility = View.GONE
        completionPanelView?.visibility = View.VISIBLE

        windowParams.flags = windowParams.flags or
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        windowParams.width = dp(this, 280)
        windowParams.height = dp(this, 140)
        runCatching { windowManager?.updateViewLayout(rootView, windowParams) }

        // Auto-dismiss after delay; user can tap "关闭" to dismiss sooner.
        val r = Runnable { stopSelf() }
        autoDismissRunnable = r
        mainHandler.postDelayed(r, delayMs)
    }

    private fun cancelAutoDismiss() {
        autoDismissRunnable?.let { mainHandler.removeCallbacks(it) }
        autoDismissRunnable = null
    }

    /** Switch back to the collapsed icon without auto-dismissing the service. */
    private fun switchToCollapsed() {
        if (rootView == null) return
        isExpanded = false
        iconView?.visibility = View.VISIBLE
        panelView?.visibility = View.GONE
        authPanelView?.visibility = View.GONE
        completionPanelView?.visibility = View.GONE
        windowParams.flags = windowParams.flags or
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        windowParams.width = dp(this, 130)
        windowParams.height = dp(this, 36)
        runCatching { windowManager?.updateViewLayout(rootView, windowParams) }
    }

    // ── Mode toggle ───────────────────────────────────────────────────────────

    private fun toggleExpanded() {
        isExpanded = !isExpanded
        val root = rootView ?: return
        val wm = windowManager ?: return

        if (isExpanded) {
            iconView?.visibility = View.GONE
            panelView?.visibility = View.VISIBLE
            windowParams.width = dp(this, 280)
            windowParams.height = dp(this, 180)
            windowParams.flags = windowParams.flags and
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE.inv()
        } else {
            panelView?.visibility = View.GONE
            iconView?.visibility = View.VISIBLE
            windowParams.width = dp(this, 130)
            windowParams.height = dp(this, 36)
            windowParams.flags = windowParams.flags or
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        }

        try {
            wm.updateViewLayout(root, windowParams)
        } catch (_: Exception) {}
    }

    private fun bringAppToForeground() {
        packageManager.getLaunchIntentForPackage(packageName)?.let { intent ->
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            startActivity(intent)
        }
    }
}
