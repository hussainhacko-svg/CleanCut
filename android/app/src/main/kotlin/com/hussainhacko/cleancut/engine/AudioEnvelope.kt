package com.hussainhacko.cleancut.engine

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/** A linear gain sample at clip-relative timeline time [timeUs]. */
data class VolumeSample(
    val timeUs: Long,
    val gain: Float,
)

/**
 * Pure-Kotlin audio gain curve and edge fades for a single clip (Phase 9).
 *
 * Kept Media3-free so the envelope math can be JVM unit-tested directly.
 */
data class AudioEnvelope(
    val samples: List<VolumeSample> = listOf(VolumeSample(0L, 1f)),
    val fadeInUs: Long = 0L,
    val fadeOutUs: Long = 0L,
    val muted: Boolean = false,
) {
    /**
     * Evaluates the total linear gain at clip-relative timeline time [timeUs]
     * for a clip lasting [clipDurationUs], combining keyframed volume, clip
     * fades, and optional transition crossfades ([inCrossfadeUs], [outCrossfadeUs]).
     */
    fun gainAt(
        timeUs: Long,
        clipDurationUs: Long,
        inCrossfadeUs: Long = 0L,
        outCrossfadeUs: Long = 0L,
    ): Float {
        if (muted) return 0f
        var gain = volumeAt(timeUs)
        if (gain <= 0f) return 0f

        val (effIn, effOut) = effectiveFades(fadeInUs, fadeOutUs, clipDurationUs)
        if (effIn > 0L && timeUs < effIn) {
            val t = (timeUs.toDouble() / effIn.toDouble()).coerceIn(0.0, 1.0)
            gain *= sin(t * HALF_PI).toFloat()
        }
        if (effOut > 0L && clipDurationUs > 0L) {
            val outStart = (clipDurationUs - effOut).coerceAtLeast(0L)
            if (timeUs > outStart) {
                val t = ((timeUs - outStart).toDouble() / effOut.toDouble()).coerceIn(0.0, 1.0)
                gain *= cos(t * HALF_PI).toFloat()
            }
        }
        if (inCrossfadeUs > 1L && timeUs < inCrossfadeUs) {
            val t = (timeUs.toDouble() / inCrossfadeUs.toDouble()).coerceIn(0.0, 1.0)
            gain *= sin(t * HALF_PI).toFloat()
        }
        if (outCrossfadeUs > 1L && clipDurationUs > 0L) {
            val xStart = (clipDurationUs - outCrossfadeUs).coerceAtLeast(0L)
            if (timeUs > xStart) {
                val t = ((timeUs - xStart).toDouble() / outCrossfadeUs.toDouble()).coerceIn(0.0, 1.0)
                gain *= cos(t * HALF_PI).toFloat()
            }
        }
        return gain.coerceIn(MIN_GAIN, MAX_GAIN)
    }

    /** Piecewise-linear interpolation of [samples] at [timeUs]. */
    fun volumeAt(timeUs: Long): Float {
        if (samples.isEmpty()) return 1f
        if (samples.size == 1 || timeUs <= samples.first().timeUs) {
            return samples.first().gain.coerceIn(MIN_GAIN, MAX_GAIN)
        }
        if (timeUs >= samples.last().timeUs) {
            return samples.last().gain.coerceIn(MIN_GAIN, MAX_GAIN)
        }
        var lo = 0
        var hi = samples.lastIndex
        while (hi - lo > 1) {
            val mid = (lo + hi) ushr 1
            if (samples[mid].timeUs <= timeUs) lo = mid else hi = mid
        }
        val a = samples[lo]
        val b = samples[hi]
        val span = (b.timeUs - a.timeUs).coerceAtLeast(1L)
        val t = ((timeUs - a.timeUs).toDouble() / span.toDouble()).coerceIn(0.0, 1.0)
        return (a.gain + (b.gain - a.gain) * t).toFloat().coerceIn(MIN_GAIN, MAX_GAIN)
    }

    companion object {
        const val MIN_GAIN = 0f
        const val MAX_GAIN = 2f
        private const val HALF_PI = PI / 2.0

        val UNITY = AudioEnvelope()

        fun of(spec: AudioEnvelopeSpec?, muted: Boolean = false): AudioEnvelope {
            if (spec == null) return AudioEnvelope(muted = muted)
            val parsed = spec.volumeSamples
                .map { s ->
                    val g = if (s.gain.isFinite()) s.gain.toFloat().coerceIn(MIN_GAIN, MAX_GAIN) else 1f
                    VolumeSample(s.timeUs.coerceAtLeast(0L), g)
                }
                .sortedBy { it.timeUs }
                .ifEmpty { listOf(VolumeSample(0L, 1f)) }
            return AudioEnvelope(
                samples = parsed,
                fadeInUs = spec.fadeInUs.coerceAtLeast(0L),
                fadeOutUs = spec.fadeOutUs.coerceAtLeast(0L),
                muted = muted,
            )
        }

        /** Scales [fadeInUs] and [fadeOutUs] proportionally if their sum exceeds [durationUs]. */
        fun effectiveFades(fadeInUs: Long, fadeOutUs: Long, durationUs: Long): Pair<Long, Long> {
            if (durationUs <= 0L) return 0L to 0L
            val rawIn = fadeInUs.coerceAtLeast(0L)
            val rawOut = fadeOutUs.coerceAtLeast(0L)
            val total = rawIn + rawOut
            if (total <= durationUs) return rawIn to rawOut
            val scale = durationUs.toDouble() / total.toDouble()
            val effIn = Math.round(rawIn * scale).coerceIn(0L, durationUs)
            val effOut = (durationUs - effIn).coerceIn(0L, durationUs)
            return effIn to effOut
        }
    }
}

/**
 * Mutable audio-envelope handle shared between the main thread (live updates)
 * and Media3's audio processing thread.
 */
class LiveAudioEnvelope(
    @Volatile var envelope: AudioEnvelope,
    @Volatile var clipDurationUs: Long,
    @Volatile var inCrossfadeUs: Long = 0L,
    @Volatile var outCrossfadeUs: Long = 0L,
)
