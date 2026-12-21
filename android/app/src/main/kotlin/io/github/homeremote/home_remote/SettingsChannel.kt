package io.github.homeremote.home_remote

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Keeps the chosen language and the saved remotes on the phone. */
class SettingsChannel(context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val preferences = context.getSharedPreferences("settings", Context.MODE_PRIVATE)
    private val channel = MethodChannel(messenger, CHANNEL_NAME)

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getLanguage" -> read(LANGUAGE, result)
            "setLanguage" -> write(LANGUAGE, call, result)
            "getRemotes" -> read(REMOTES, result)
            "setRemotes" -> write(REMOTES, call, result)
            else -> result.notImplemented()
        }
    }

    private fun read(key: String, result: MethodChannel.Result) {
        result.success(preferences.getString(key, null))
    }

    private fun write(key: String, call: MethodCall, result: MethodChannel.Result) {
        // Storing null removes the value.
        preferences.edit().putString(key, call.arguments as? String).apply()
        result.success(null)
    }

    private companion object {
        const val CHANNEL_NAME = "io.github.homeremote/settings"
        const val LANGUAGE = "language"
        const val REMOTES = "remotes"
    }
}
