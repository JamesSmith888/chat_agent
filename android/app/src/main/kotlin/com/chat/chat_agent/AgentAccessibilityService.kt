package com.chat.chat_agent

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.annotation.SuppressLint
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Path
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import androidx.annotation.RequiresApi
import java.io.ByteArrayOutputStream

/**
 * AccessibilityService that provides AI Agent control over the Android device.
 *
 * The service is controlled entirely via [AccessibilityPlugin] using a
 * MethodChannel.  It holds a companion-object singleton reference so that
 * the plugin can call its methods at any time after the service is connected.
 *
 * Capabilities:
 *  - takeScreenshot  — JPEG bitmap capture (API 30+)
 *  - performTap      — single-tap at (x, y) using GestureDescription (API 24+)
 *  - performSwipe    — swipe gesture between two points
 *  - typeText        — inject text into the focused node via ACTION_SET_TEXT
 *  - pressGlobalAction — BACK / HOME / RECENTS / NOTIFICATIONS
 *  - getScreenText   — structured accessibility-tree text dump (≤ 5 000 chars)
 *  - findAndTap      — locate a node by visible text and perform ACTION_CLICK
 *  - launchApp       — open an application by package name
 */
class AgentAccessibilityService : AccessibilityService() {

    companion object {
        /** Non-null while the service is active (between onServiceConnected / onUnbind). */
        @Volatile
        var instance: AgentAccessibilityService? = null
            private set

        /** True when [instance] is operational. */
        val isConnected: Boolean get() = instance != null

        // ── Gesture constants ────────────────────────────────────────────────

        /** Duration of a simulated tap in milliseconds. */
        private const val TAP_DURATION_MS = 100L

        /** Maximum total characters returned by [getScreenText]. */
        private const val SCREEN_TEXT_MAX_CHARS = 5_000

        /** Max depth when traversing the accessibility tree. */
        private const val TREE_MAX_DEPTH = 12

        /** JPEG quality for screenshot compression (0-100).
         *  40 % produces ~15-20 KB base64 vs ~80-100 KB at 80 %, keeping the
         *  vision-model token cost under 6 K even without a vision model. */
        private const val SCREENSHOT_JPEG_QUALITY = 40

        /** Max long side of the screenshot in pixels (aspect-ratio preserved).
         *  512 px is sufficient for UI element recognition while halving the
         *  data size compared to 1024 px. */
        private const val SCREENSHOT_MAX_SIDE = 512
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    // ── Lifecycle ────────────────────────────────────────────────────────────

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        // Notify the Flutter EventChannel so the Settings tile updates instantly.
        AccessibilityPlugin.notifyConnected()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // We do not process events reactively; the plugin drives all actions.
    }

    override fun onInterrupt() {
        // Required override — no-op for a command-driven service.
    }

    override fun onUnbind(intent: Intent?): Boolean {
        instance = null
        // Notify the Flutter EventChannel so the Settings tile updates instantly.
        AccessibilityPlugin.notifyDisconnected()
        return super.onUnbind(intent)
    }

    // ── Screenshot ───────────────────────────────────────────────────────────

    /**
     * Capture the current screen and return it as a base64-encoded JPEG string,
     * or null if the API is not available or capture failed.
     *
     * Requires Android 11 (API 30).
     */
    fun takeScreenshot(callback: (String?) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            callback(null)
            return
        }
        // Temporarily hide the floating overlay so it does not appear in the
        // captured bitmap.  Wait one frame (~32 ms) for the compositor to
        // remove the overlay pixels before capturing.
        val overlay = FloatingOverlayService.instance
        overlay?.setOverlayVisible(false)
        mainHandler.postDelayed({
            takeScreenshotCompat { result ->
                overlay?.setOverlayVisible(true)
                callback(result)
            }
        }, 48)
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun takeScreenshotCompat(callback: (String?) -> Unit) {
        takeScreenshot(
            Display.DEFAULT_DISPLAY,
            mainExecutor,
            object : TakeScreenshotCallback {
                override fun onSuccess(screenshotResult: ScreenshotResult) {
                    try {
                        val bitmap = Bitmap.wrapHardwareBuffer(
                            screenshotResult.hardwareBuffer,
                            screenshotResult.colorSpace,
                        )?.copy(Bitmap.Config.ARGB_8888, false)
                        screenshotResult.hardwareBuffer.close()
                        if (bitmap == null) {
                            callback(null)
                            return
                        }
                        val scaled = scaleBitmap(bitmap)
                        val out = ByteArrayOutputStream()
                        scaled.compress(Bitmap.CompressFormat.JPEG, SCREENSHOT_JPEG_QUALITY, out)
                        if (scaled !== bitmap) scaled.recycle()
                        bitmap.recycle()
                        val b64 = android.util.Base64.encodeToString(
                            out.toByteArray(),
                            android.util.Base64.NO_WRAP,
                        )
                        callback(b64)
                    } catch (e: Exception) {
                        callback(null)
                    }
                }

                override fun onFailure(errorCode: Int) {
                    callback(null)
                }
            },
        )
    }

    /** Scale [src] so that neither dimension exceeds [SCREENSHOT_MAX_SIDE]. */
    private fun scaleBitmap(src: Bitmap): Bitmap {
        val w = src.width.toFloat()
        val h = src.height.toFloat()
        val maxSide = SCREENSHOT_MAX_SIDE.toFloat()
        if (w <= maxSide && h <= maxSide) return src
        val scale = maxSide / maxOf(w, h)
        return Bitmap.createScaledBitmap(src, (w * scale).toInt(), (h * scale).toInt(), true)
    }

    // ── Gestures ─────────────────────────────────────────────────────────────

    /**
     * Perform a single tap at ([x], [y]) in screen coordinates.
     *
     * Requires Android 7 (API 24) for [GestureDescription].
     */
    fun performTap(x: Float, y: Float, callback: (Boolean) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            callback(false)
            return
        }
        val path = Path().apply { moveTo(x, y) }
        val stroke = GestureDescription.StrokeDescription(path, 0, TAP_DURATION_MS)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        dispatchGesture(gesture, object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription) = callback(true)
            override fun onCancelled(gestureDescription: GestureDescription) = callback(false)
        }, mainHandler)
    }

    /**
     * Swipe from ([fromX], [fromY]) to ([toX], [toY]) over [durationMs] ms.
     */
    fun performSwipe(
        fromX: Float,
        fromY: Float,
        toX: Float,
        toY: Float,
        durationMs: Long,
        callback: (Boolean) -> Unit,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            callback(false)
            return
        }
        val path = Path().apply {
            moveTo(fromX, fromY)
            lineTo(toX, toY)
        }
        val stroke = GestureDescription.StrokeDescription(path, 0, durationMs.coerceAtLeast(100L))
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        dispatchGesture(gesture, object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription) = callback(true)
            override fun onCancelled(gestureDescription: GestureDescription) = callback(false)
        }, mainHandler)
    }

    // ── Text input ───────────────────────────────────────────────────────────

    /**
     * Type [text] into the currently focused input field.
     *
     * Strategy:
     *  1. Find the focused node that accepts text input.
     *  2. Attempt [AccessibilityNodeInfo.ACTION_SET_TEXT] (API 21+).
     *  3. If [clearFirst] is true, the existing text is replaced.
     */
    fun typeText(text: String, clearFirst: Boolean, callback: (Boolean) -> Unit) {
        val root = rootInActiveWindow
        if (root == null) {
            callback(false)
            return
        }
        val target: AccessibilityNodeInfo? = findFocusedInput(root)
            ?: findFirstEditableNode(root)
        if (target == null) {
            root.recycle()
            callback(false)
            return
        }
        try {
            // Focus the node first so the soft keyboard does not interfere.
            target.performAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS)

            val newText = if (clearFirst) {
                text
            } else {
                val existing = target.text?.toString() ?: ""
                existing + text
            }
            val args = android.os.Bundle().apply {
                putCharSequence(
                    AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
                    newText,
                )
            }
            val ok = target.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
            callback(ok)
        } finally {
            target.recycle()
            root.recycle()
        }
    }

    /** Find the node that currently holds accessibility focus and accepts text. */
    private fun findFocusedInput(root: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        return root.findFocus(AccessibilityNodeInfo.FOCUS_ACCESSIBILITY)
            ?.takeIf { it.isEditable }
    }

    /** BFS for the first editable (text-input) node in the tree. */
    private fun findFirstEditableNode(root: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        val queue: ArrayDeque<AccessibilityNodeInfo> = ArrayDeque()
        queue.add(root)
        while (queue.isNotEmpty()) {
            val node = queue.removeFirst()
            if (node.isEditable) return node
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.add(it) }
            }
        }
        return null
    }

    // ── Global actions ───────────────────────────────────────────────────────

    /**
     * Press a system-level button.
     *
     * [action] must be one of: "BACK", "HOME", "RECENTS", "NOTIFICATIONS".
     */
    fun pressGlobalAction(action: String, callback: (Boolean) -> Unit) {
        val id = when (action.uppercase()) {
            "BACK"          -> GLOBAL_ACTION_BACK
            "HOME"          -> GLOBAL_ACTION_HOME
            "RECENTS"       -> GLOBAL_ACTION_RECENTS
            "NOTIFICATIONS" -> GLOBAL_ACTION_NOTIFICATIONS
            "POWER_DIALOG"  -> GLOBAL_ACTION_POWER_DIALOG
            else -> {
                callback(false)
                return
            }
        }
        callback(performGlobalAction(id))
    }

    // ── Window filtering ─────────────────────────────────────────────────────

    /**
     * Collect root [AccessibilityNodeInfo]s from all on-screen windows,
     * **excluding** windows that belong to this application (the floating
     * overlay, our own Activity, etc.).
     *
     * Falls back to [rootInActiveWindow] when the multi-window API is
     * unavailable or returns no foreign windows.
     *
     * **Caller must recycle every returned node.**
     */
    private fun getNonSelfRootNodes(): List<AccessibilityNodeInfo> {
        val ownPackage = packageName
        val roots = mutableListOf<AccessibilityNodeInfo>()
        try {
            for (window in windows) {
                val root = window.root ?: continue
                if (root.packageName?.toString() == ownPackage) {
                    root.recycle()
                    continue
                }
                roots.add(root)
            }
        } catch (_: Exception) {
            // windows API may throw on some OEM ROMs; fall through.
        }
        if (roots.isEmpty()) {
            // Fallback: use rootInActiveWindow (better than nothing).
            rootInActiveWindow?.let { roots.add(it) }
        }
        return roots
    }

    // ── Screen text ──────────────────────────────────────────────────────────

    /**
     * Traverse the live accessibility tree and return a structured plain-text
     * snapshot of all visible/actionable nodes.
     *
     * Output format per node (one per line):
     *   [CLASS] "text" id=viewId clickable=true/false bounds=[l,t,r,b]
     *
     * At most [SCREEN_TEXT_MAX_CHARS] characters are returned to keep
     * the LLM context window cost predictable.
     *
     * Windows belonging to this application (e.g. the floating overlay)
     * are excluded so the LLM only sees the target app's content.
     */
    @SuppressLint("SwitchIntDef")
    fun getScreenText(): String {
        val roots = getNonSelfRootNodes()
        if (roots.isEmpty()) return "[no active window]"
        val sb = StringBuilder()
        try {
            for (root in roots) {
                traverseNode(root, 0, sb)
            }
        } finally {
            roots.forEach { it.recycle() }
        }
        return if (sb.length > SCREEN_TEXT_MAX_CHARS) {
            sb.substring(0, SCREEN_TEXT_MAX_CHARS) + "\n[truncated]"
        } else {
            sb.toString()
        }
    }

    private fun traverseNode(node: AccessibilityNodeInfo, depth: Int, sb: StringBuilder) {
        if (depth > TREE_MAX_DEPTH || sb.length >= SCREEN_TEXT_MAX_CHARS) return

        val text = node.text?.toString()?.trim()
        val contentDesc = node.contentDescription?.toString()?.trim()
        val label = when {
            !text.isNullOrEmpty() -> text
            !contentDesc.isNullOrEmpty() -> contentDesc
            else -> null
        }

        // Only emit nodes that carry visible information or are interactable.
        val interactable = node.isClickable || node.isLongClickable ||
                node.isCheckable || node.isEditable || node.isFocusable

        if (label != null || interactable) {
            val cls = node.className?.toString()?.substringAfterLast('.') ?: "View"
            val bounds = android.graphics.Rect().also { node.getBoundsInScreen(it) }
            val viewId = node.viewIdResourceName?.substringAfter('/') ?: ""

            sb.append("  ".repeat(depth))
            sb.append("[$cls]")
            if (label != null) sb.append(" \"$label\"")
            if (viewId.isNotEmpty()) sb.append(" id=$viewId")
            if (node.isClickable) sb.append(" clickable")
            if (node.isEditable) sb.append(" editable")
            if (node.isChecked) sb.append(" checked")
            sb.append(" bounds=[${bounds.left},${bounds.top},${bounds.right},${bounds.bottom}]")
            sb.append('\n')
        }

        for (i in 0 until node.childCount) {
            node.getChild(i)?.let { child ->
                traverseNode(child, depth + 1, sb)
                child.recycle()
            }
        }
    }

    // ── Find and tap ─────────────────────────────────────────────────────────

    /**
     * Locate a node whose [AccessibilityNodeInfo.getText] or
     * [AccessibilityNodeInfo.getContentDescription] contains [text] (case-insensitive)
     * and perform [AccessibilityNodeInfo.ACTION_CLICK] on it.
     *
     * Falls back to the parent node if the located node itself is not clickable.
     * Returns true when a click was successfully dispatched.
     */
    fun findAndTap(text: String, callback: (Boolean) -> Unit) {
        val roots = getNonSelfRootNodes()
        if (roots.isEmpty()) {
            callback(false)
            return
        }
        try {
            for (root in roots) {
                // findAccessibilityNodeInfosByText does a case-insensitive substring match.
                val nodes = root.findAccessibilityNodeInfosByText(text)
                if (nodes.isNullOrEmpty()) continue
                for (node in nodes) {
                    val clickable = findClickable(node)
                    if (clickable != null) {
                        try {
                            val ok = clickable.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                            if (ok) {
                                callback(true)
                                return
                            }
                        } finally {
                            if (clickable !== node) clickable.recycle()
                        }
                    }
                    node.recycle()
                }
            }
            callback(false)
        } finally {
            roots.forEach { it.recycle() }
        }
    }

    /**
     * Return [node] itself if clickable, otherwise walk up to the nearest
     * clickable ancestor (up to 4 levels).
     */
    private fun findClickable(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        if (node.isClickable) return node
        var parent = node.parent
        var depth = 0
        while (parent != null && depth < 4) {
            if (parent.isClickable) return parent
            val next = parent.parent
            parent.recycle()
            parent = next
            depth++
        }
        parent?.recycle()
        return null
    }

    // ── Launch app ───────────────────────────────────────────────────────────

    /**
     * Launch the application identified by [packageName].
     * Returns false if no launcher intent exists for that package.
     */
    fun launchApp(packageName: String, callback: (Boolean) -> Unit) {
        val intent = packageManager.getLaunchIntentForPackage(packageName)
        if (intent == null) {
            callback(false)
            return
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
            callback(true)
        } catch (e: Exception) {
            callback(false)
        }
    }
}
