package io.github.homeremote.home_remote

import android.content.Context
import android.hardware.ConsumerIrManager
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import kotlin.math.abs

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

    private fun transmit(frequency: Int, pattern: IntArray): Boolean {
        val manager = irManager?.takeIf { it.hasIrEmitter() } ?: return false
        if (!isValidPattern(pattern)) return false
        val carrier = supportedCarrier(manager, frequency) ?: return false
        return try {
            manager.transmit(carrier, pattern)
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

    // Some phones list single frequencies instead of ranges. Receivers tolerate a
    // carrier that is a few percent off, so the closest supported one is used.
    // Some phones list nothing; the system service then has the final say.
    private fun supportedCarrier(manager: ConsumerIrManager, frequency: Int): Int? {
        if (frequency <= 0) return null
        val ranges = try {
            manager.carrierFrequencies.orEmpty()
        } catch (e: RuntimeException) {
            Log.w(TAG, "Could not read carrier frequencies", e)
            return frequency
        }
        if (ranges.isEmpty()) return frequency
        return ranges
            .map { frequency.coerceIn(it.minFrequency, it.maxFrequency) }
            .minByOrNull { abs(it - frequency) }
            ?.takeIf { abs(it - frequency) <= frequency / 10 }
    }

    private companion object {
        const val TAG = "IrChannel"
        const val CHANNEL_NAME = "io.github.homeremote/ir"

        // Android rejects patterns longer than two seconds.
        const val MAX_PATTERN_MICROS = 2_000_000L
    }
}
