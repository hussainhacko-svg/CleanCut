package com.hussainhacko.cleancut.engine

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.util.Util
import java.nio.ByteBuffer
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * Media3 [AudioProcessor] that applies a live [LiveAudioEnvelope] (keyframed
 * volume up to 200%, clip fade-in/fade-out, mute, and transition crossfades)
 * with clipping protection on both 16-bit and float PCM.
 *
 * Unlike Media3's built-in `GainProcessor`, this processor safely saturates
 * boosted 16-bit samples (`> 1.0f`) instead of wrapping around `Short`, and
 * reads [live] on every buffer so live volume/mute/fade edits take effect
 * immediately without rebuilding the composition.
 */
@OptIn(UnstableApi::class)
class AudioEnvelopeProcessor(
    private val live: LiveAudioEnvelope,
) : BaseAudioProcessor() {
    private var readFrames: Long = 0L

    override fun onConfigure(
        inputAudioFormat: AudioProcessor.AudioFormat,
    ): AudioProcessor.AudioFormat {
        val encoding = inputAudioFormat.encoding
        if (encoding != C.ENCODING_PCM_16BIT && encoding != C.ENCODING_PCM_FLOAT) {
            throw AudioProcessor.UnhandledAudioFormatException(
                "Expected 16-bit or float PCM",
                inputAudioFormat,
            )
        }
        return inputAudioFormat
    }

    override fun isActive(): Boolean =
        super.isActive() && inputAudioFormat != AudioProcessor.AudioFormat.NOT_SET

    override fun onFlush(streamMetadata: AudioProcessor.StreamMetadata) {
        readFrames = Util.durationUsToSampleCount(
            streamMetadata.positionOffsetUs,
            inputAudioFormat.sampleRate,
        )
    }

    override fun onReset() {
        readFrames = 0L
    }

    override fun queueInput(inputBuffer: ByteBuffer) {
        if (!inputBuffer.hasRemaining()) return
        val format = inputAudioFormat
        val bytesPerFrame = format.bytesPerFrame
        if (bytesPerFrame <= 0) return
        val frameCount = inputBuffer.remaining() / bytesPerFrame
        if (frameCount <= 0) return

        val output = replaceOutputBuffer(frameCount * bytesPerFrame)
        val env = live.envelope
        val clipDurationUs = live.clipDurationUs
        val inCross = live.inCrossfadeUs
        val outCross = live.outCrossfadeUs
        val sampleRate = format.sampleRate.toLong()
        val channels = format.channelCount
        val isFloat = format.encoding == C.ENCODING_PCM_FLOAT

        for (f in 0 until frameCount) {
            val timeUs = if (sampleRate > 0L) (readFrames * 1_000_000L) / sampleRate else 0L
            val gain = env.gainAt(timeUs, clipDurationUs, inCross, outCross)
            if (isFloat) {
                for (c in 0 until channels) {
                    output.putFloat(scaleFloatSample(inputBuffer.float, gain))
                }
            } else {
                for (c in 0 until channels) {
                    val scaled = (inputBuffer.short * gain).roundToInt()
                        .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
                    output.putShort(scaled.toShort())
                }
            }
            readFrames++
        }
        output.flip()
    }

    companion object {
        /**
         * [sample] scaled by [gain]. Only a boost is limited, and never below
         * the sample's own level: float PCM may legitimately exceed 1.0, and
         * a clip at 100% must pass through untouched.
         */
        fun scaleFloatSample(sample: Float, gain: Float): Float {
            val out = sample * gain
            if (gain <= 1f) return out
            val limit = maxOf(1f, abs(sample))
            return out.coerceIn(-limit, limit)
        }
    }
}
