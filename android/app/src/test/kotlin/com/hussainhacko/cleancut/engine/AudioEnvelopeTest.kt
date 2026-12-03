package com.hussainhacko.cleancut.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.sqrt

class AudioEnvelopeTest {
    @Test
    fun `constant volume and mute`() {
        val boost = AudioEnvelope(samples = listOf(VolumeSample(0L, 1.5f)))
        assertEquals(1.5f, boost.gainAt(500_000L, 2_000_000L), 1e-5f)

        val muted = boost.copy(muted = true)
        assertEquals(0f, muted.gainAt(500_000L, 2_000_000L), 1e-5f)
    }

    @Test
    fun `keyframed volume interpolates linearly and holds edges`() {
        val env = AudioEnvelope(
            samples = listOf(
                VolumeSample(1_000_000L, 0.5f),
                VolumeSample(3_000_000L, 1.5f),
            ),
        )
        assertEquals(0.5f, env.volumeAt(0L), 1e-5f)
        assertEquals(0.5f, env.volumeAt(1_000_000L), 1e-5f)
        assertEquals(1.0f, env.volumeAt(2_000_000L), 1e-5f)
        assertEquals(1.5f, env.volumeAt(3_000_000L), 1e-5f)
        assertEquals(1.5f, env.volumeAt(5_000_000L), 1e-5f)
    }

    @Test
    fun `equal power fade in and fade out`() {
        val env = AudioEnvelope(fadeInUs = 1_000_000L, fadeOutUs = 1_000_000L)
        val dur = 4_000_000L
        assertEquals(0f, env.gainAt(0L, dur), 1e-5f)
        assertEquals(sqrt(0.5f), env.gainAt(500_000L, dur), 1e-4f)
        assertEquals(1f, env.gainAt(2_000_000L, dur), 1e-5f)
        assertEquals(sqrt(0.5f), env.gainAt(3_500_000L, dur), 1e-4f)
        assertEquals(0f, env.gainAt(dur, dur), 1e-5f)
    }

    @Test
    fun `overlapping fades scale proportionally`() {
        val (effIn, effOut) = AudioEnvelope.effectiveFades(
            fadeInUs = 3_000_000L,
            fadeOutUs = 1_000_000L,
            durationUs = 2_000_000L,
        )
        assertEquals(1_500_000L, effIn)
        assertEquals(500_000L, effOut)
    }

    @Test
    fun `audio tracks extend composition duration and hot-swap envelopes`() {
        val env1 = AudioEnvelopeSpec(listOf(VolumeSampleSpec(0L, 1.0)), 0L, 0L)
        val env2 = AudioEnvelopeSpec(listOf(VolumeSampleSpec(0L, 1.8)), 500_000L, 250_000L)
        val audio1 = AudioClipSpec(
            startUs = 2_000_000L,
            uri = "content://a",
            sourceDurationUs = 5_000_000L,
            sourceInUs = 0L,
            sourceOutUs = 5_000_000L,
            speed = 1.0,
            keepPitch = true,
            muted = false,
            envelope = env1,
        )
        val audio2 = audio1.copy(muted = true, envelope = env2)
        val spec1 = CompositionSpec(
            clips = emptyList(),
            canvasWidth = 1080,
            canvasHeight = 1920,
            frameRate = 30,
            background = backgroundSpec(),
            overlayTracks = emptyList(),
            textTracks = emptyList(),
            audioTracks = listOf(AudioTrackSpec(listOf(audio1))),
        )
        val spec2 = spec1.copy(audioTracks = listOf(AudioTrackSpec(listOf(audio2))))

        val plan1 = CompositionPlan.of(spec1)
        val plan2 = CompositionPlan.of(spec2)

        assertFalse(plan1.isEmpty)
        assertTrue(plan1.hasAudioTracks)
        assertEquals(7_000_000L, plan1.durationUs)
        assertEquals(7_000_000L, plan1.trailingBlankUs)
        // Envelope/mute edits keep the exact same structureKey for zero-rebuild updates.
        assertEquals(plan1.structureKey, plan2.structureKey)

        // Changing startUs or trim DOES change structureKey.
        val moved = spec1.copy(audioTracks = listOf(AudioTrackSpec(listOf(audio1.copy(startUs = 3_000_000L)))))
        assertNotEquals(plan1.structureKey, CompositionPlan.of(moved).structureKey)

        // Audio track segments include leading gap before startUs.
        val segs = plan1.audioTracks.single().segments(plan1.durationUs)
        assertEquals(2, segs.size)
        assertEquals(LaneSegment.Gap(0L, 2_000_000L), segs[0])
        assertEquals(LaneSegment.Clip(0, 2_000_000L, 7_000_000L), segs[1])
    }

    @Test
    fun `float samples above full scale pass through unless boosted`() {
        val scale = AudioEnvelopeProcessor::scaleFloatSample
        // 100% and cuts never clip, even above 1.0.
        assertEquals(1.2f, scale(1.2f, 1f), 1e-6f)
        assertEquals(-0.6f, scale(-1.2f, 0.5f), 1e-6f)
        // A boost saturates at full scale...
        assertEquals(1f, scale(0.8f, 2f), 1e-6f)
        assertEquals(-1f, scale(-0.8f, 2f), 1e-6f)
        assertEquals(0.6f, scale(0.3f, 2f), 1e-6f)
        // ...but never below the sample's own level.
        assertEquals(1.2f, scale(1.2f, 1.5f), 1e-6f)
    }
}

