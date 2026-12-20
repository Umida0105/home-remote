package io.github.homeremote.home_remote

import android.content.Context
import android.hardware.ConsumerIrManager
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class IrChannel(context: Context, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val irManager =
        context.getSystemService(Context.CONSUMER_IR_SERVICE) as? ConsumerIrManager

    // ConsumerIrManager.transmit blocks until the whole pattern has been sent.
    private val channel = MethodChannel(
        messenger,
        CHANNEL_NAME,
        StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue(),
    )

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasIrEmitter" -> result.success(hasIrEmitter())
            "getCarrierFrequencies" -> result.success(getCarrierFrequencies())
            "transmit" -> {
                val frequency = call.argument<Any>("frequency") as? Int
                val pattern = call.argument<Any>("pattern") as? IntArray
                result.success(
                    frequency != null && pattern != null && transmit(frequency, pattern),
                )
            }
            else -> result.notImplemented()
        }
    }

    private fun hasIrEmitter(): Boolean = irManager?.hasIrEmitter() == true

    private fun getCarrierFrequencies(): IntArray {
        val manager = irManager?.takeIf { it.hasIrEmitter() } ?: return IntArray(0)
        return try {
            manager.carrierFrequencies.orEmpty()
                .flatMap { listOf(it.minFrequency, it.maxFrequency) }
                .toIntArray()
        } catch (e: RuntimeException) {
            Log.w(TAG, "Could not read carrier frequencies", e)
            IntArray(0)
        }
    }

    private fun transmit(frequency: Int, pattern: IntArray): Boolean {
        val manager = irManager?.takeIf { it.hasIrEmitter() } ?: return false
        if (!isValidPattern(pattern) || !isSupportedFrequency(frequency)) return false
        return try {
            manager.transmit(frequency, pattern)
            true
        } catch (e: RuntimeException) {
            Log.w(TAG, "IR transmission failed", e)
            false
        }
    }

    private fun isValidPattern(pattern: IntArray): Boolean =
        pattern.isNotEmpty() &&
            pattern.all { it > 0 } &&
            pattern.sumOf { it.toLong() } <= MAX_PATTERN_MICROS

    // Some devices report no ranges; the system service then has the final say.
    private fun isSupportedFrequency(frequency: Int): Boolean {
        if (frequency <= 0) return false
        val ranges = getCarrierFrequencies()
        return ranges.isEmpty() ||
            (ranges.indices step 2).any { frequency in ranges[it]..ranges[it + 1] }
    }

    private companion object {
        const val TAG = "IrChannel"
        const val CHANNEL_NAME = "io.github.homeremote/ir"

        // Android rejects patterns longer than two seconds.
        const val MAX_PATTERN_MICROS = 2_000_000L
    }
}
