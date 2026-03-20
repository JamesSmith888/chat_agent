package com.chat.chat_agent

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    private var appUpdatePlugin: AppUpdatePlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        appUpdatePlugin = AppUpdatePlugin(this)
        AppUpdatePlugin.register(flutterEngine, this)
    }

    override fun onDestroy() {
        super.onDestroy()
        appUpdatePlugin?.dispose()
    }
}
