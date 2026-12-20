package io.github.homeremote.home_remote

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var irChannel: IrChannel? = null
    private var settingsChannel: SettingsChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        irChannel = IrChannel(applicationContext, messenger)
        settingsChannel = SettingsChannel(applicationContext, messenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        irChannel?.dispose()
        irChannel = null
        settingsChannel?.dispose()
        settingsChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
