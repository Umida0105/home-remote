package io.github.homeremote.home_remote

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Keeps the chosen language on the phone. */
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
            "getLanguage" -> result.success(preferences.getString(LANGUAGE, null))
            "setLanguage" -> {
                // Storing null removes the choice.
                preferences.edit().putString(LANGUAGE, call.arguments as? String).apply()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private companion object {
        const val CHANNEL_NAME = "io.github.homeremote/settings"
        const val LANGUAGE = "language"
    }
}
