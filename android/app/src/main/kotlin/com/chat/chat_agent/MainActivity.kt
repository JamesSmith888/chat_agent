package com.chat.chat_agent

import android.content.res.Configuration
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    private var appUpdatePlugin: AppUpdatePlugin? = null
    private var accessibilityPlugin: AccessibilityPlugin? = null
    private var pipPlugin: PipPlugin? = null
    private var overlayPlugin: OverlayPlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        appUpdatePlugin = AppUpdatePlugin(this)
        AppUpdatePlugin.register(flutterEngine, this)
        accessibilityPlugin = AccessibilityPlugin(this)
        AccessibilityPlugin.register(flutterEngine, this)
        pipPlugin = PipPlugin.register(flutterEngine, this)
        overlayPlugin = OverlayPlugin.register(flutterEngine, this)
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration,
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        pipPlugin?.onPipModeChanged(isInPictureInPictureMode)
    }

    override fun onDestroy() {
        super.onDestroy()
        appUpdatePlugin?.dispose()
        accessibilityPlugin?.dispose()
        pipPlugin?.dispose()
        overlayPlugin?.dispose()
    }
}
