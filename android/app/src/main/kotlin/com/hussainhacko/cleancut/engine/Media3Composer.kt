package com.hussainhacko.cleancut.engine

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.OverlaySettings
import androidx.media3.common.SpeedParameters
import androidx.media3.common.VideoCompositorSettings
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.SpeedProvider
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects

/** A built composition plus the handles that change its looks and audio without a rebuild. */
class ComposedPlan(
    val composition: Composition,
    /** One per main-track plan item, in order. */
    val looks: List<LiveClipLook>,
    val background: LiveBackground,
    /** One list per overlay track, one handle per placed overlay item, in order. */
    val overlayLooks: List<List<LiveClipLook>> = emptyList(),
    /** Composition-wide live text tracks. */
    val texts: LiveTextLayers = LiveTextLayers(),
    /** Live audio envelopes for main-track items. */
    val mainAudio: List<LiveAudioEnvelope> = emptyList(),
    /** Live audio envelopes for overlay-track items. */
    val overlayAudio: List<List<LiveAudioEnvelope>> = emptyList(),
    /** Live audio envelopes for audio-track items. */
    val audioTrackEnvelopes: List<List<LiveAudioEnvelope>> = emptyList(),
) {
    /**
     * Swaps in the looks, transition types, text tracks, and audio envelopes of [plan], which
     * must have the same structure (see [CompositionPlan.structureKey]) as the plan this was
     * built from.
     */
    fun updateLooks(plan: CompositionPlan) {
        background.background = plan.background
        plan.items.forEachIndexed { i, item ->
            looks[i].style = item.style
            looks[i].transitions = plan.clipTransitionsFor(i)
            mainAudio.getOrNull(i)?.let { live ->
                live.envelope = item.audioEnvelope
                live.clipDurationUs = item.timelineDurationUs
                live.inCrossfadeUs = plan.overlapBefore(i)
                live.outCrossfadeUs = plan.overlapAfter(i)
            }
        }
        plan.overlayTracks.forEachIndexed { t, track ->
            track.items.forEachIndexed { i, placed ->
                overlayLooks[t][i].style = placed.item.style
                overlayAudio.getOrNull(t)?.getOrNull(i)?.let { live ->
                    live.envelope = placed.item.audioEnvelope
                    live.clipDurationUs = placed.item.timelineDurationUs
                }
            }
        }
        plan.audioTracks.forEachIndexed { t, track ->
            track.items.forEachIndexed { i, clip ->
                audioTrackEnvelopes.getOrNull(t)?.getOrNull(i)?.let { live ->
                    live.envelope = clip.envelope
                    live.clipDurationUs = clip.timelineDurationUs
                }
            }
        }
        texts.tracks = plan.textTracks
        texts.totalDurationUs = plan.durationUs
    }
}

/**
 * Builds the Media3 [Composition] for a [CompositionPlan]. Preview and export both
 * use this, so what the user sees is what gets exported (AGENTS.md §3).
 */
@OptIn(UnstableApi::class)
object Media3Composer {
    fun build(plan: CompositionPlan, blankFrameUri: String? = null): ComposedPlan {
        require(!plan.isEmpty) { "An empty plan has no composition" }
        val background = LiveBackground(plan.background)
        val liveTexts = LiveTextLayers(plan.textTracks, plan.durationUs)
        val compositionEffects = Effects(
            emptyList(),
            listOf(TextRenderEffect(liveTexts, plan.width, plan.height)),
        )
        val starts = plan.timelineStartsUs
        val looks = plan.items.mapIndexed { i, item ->
            LiveClipLook(item.style, starts[i], plan.clipTransitionsFor(i))
        }
        val mainAudio = plan.items.mapIndexed { i, item ->
            LiveAudioEnvelope(
                envelope = item.audioEnvelope,
                clipDurationUs = item.timelineDurationUs,
                inCrossfadeUs = plan.overlapBefore(i),
                outCrossfadeUs = plan.overlapAfter(i),
            )
        }
        val overlayLooks = plan.overlayTracks.map { track ->
            track.items.map { placed ->
                LiveClipLook(placed.item.style, placed.startUs)
            }
        }
        val overlayAudio = plan.overlayTracks.map { track ->
            track.items.map { placed ->
                LiveAudioEnvelope(
                    envelope = placed.item.audioEnvelope,
                    clipDurationUs = placed.item.timelineDurationUs,
                )
            }
        }
        val audioTrackEnvelopes = plan.audioTracks.map { track ->
            track.items.map { clip ->
                LiveAudioEnvelope(
                    envelope = clip.envelope,
                    clipDurationUs = clip.timelineDurationUs,
                )
            }
        }

        if (!plan.isMultiSequence) {
            val items = plan.items.mapIndexed { i, item ->
                val render = ClipRenderEffect(looks[i], background, plan.width, plan.height)
                val audio = if (item.isImage || item.muted) emptyList() else listOf(AudioEnvelopeProcessor(mainAudio[i]))
                editedItem(item, plan.frameRate, render, audioProcessors = audio)
            }.toMutableList()
            if (plan.trailingBlankUs > 0L && blankFrameUri != null) {
                items.add(
                    trailingBlankItem(
                        blankFrameUri,
                        startUs = plan.visualMediaDurationUs,
                        durationUs = plan.trailingBlankUs,
                        frameRate = plan.frameRate,
                        background = background,
                        width = plan.width,
                        height = plan.height,
                    ),
                )
            }
            require(items.isNotEmpty()) { "Composition without visual clips requires a blankFrameUri" }
            // Single-video-sequence fast path: stills/muted clips padded with silence so audio stays aligned.
            val videoSeq = EditedMediaItemSequence.Builder(items)
                .experimentalSetForceAudioTrack(plan.needsSilentAudio)
                .build()
            val sequences = mutableListOf(videoSeq)
            appendAudioSequences(sequences, plan, audioTrackEnvelopes)
            val composition = Composition.Builder(sequences)
                .setEffects(compositionEffects)
                .build()
            return ComposedPlan(
                composition = composition,
                looks = looks,
                background = background,
                texts = liveTexts,
                mainAudio = mainAudio,
                audioTrackEnvelopes = audioTrackEnvelopes,
            )
        }

        val sequences = mutableListOf<EditedMediaItemSequence>()

        // Overlay tracks come first: in Media3 DefaultVideoCompositor, index 0 renders on top.
        plan.overlayTracks.forEachIndexed { t, track ->
            val trackTypes = if (track.hasAudio) {
                setOf(C.TRACK_TYPE_VIDEO, C.TRACK_TYPE_AUDIO)
            } else {
                setOf(C.TRACK_TYPE_VIDEO)
            }
            val builder = EditedMediaItemSequence.Builder(trackTypes)
            for (segment in track.segments(plan.durationUs)) {
                when (segment) {
                    is LaneSegment.Gap -> builder.addGap(segment.durationUs)
                    is LaneSegment.Clip -> {
                        val i = segment.itemIndex
                        val placed = track.items[i]
                        val render = ClipRenderEffect(
                            overlayLooks[t][i],
                            background,
                            plan.width,
                            plan.height,
                            isOverlay = true,
                            overlayDrawsBackgroundAt = { timeUs -> plan.overlayDrawsBackgroundAt(t, timeUs) },
                        )
                        val audio = if (placed.item.isImage || placed.item.muted) {
                            emptyList()
                        } else {
                            listOf(AudioEnvelopeProcessor(overlayAudio[t][i]))
                        }
                        builder.addItem(
                            editedItem(placed.item, plan.frameRate, render, audioProcessors = audio),
                        )
                    }
                }
            }
            sequences.add(builder.build())
        }

        if (plan.items.isNotEmpty()) {
            val laneTracks = if (plan.hasVideo) {
                setOf(C.TRACK_TYPE_VIDEO, C.TRACK_TYPE_AUDIO)
            } else {
                setOf(C.TRACK_TYPE_VIDEO)
            }
            if (plan.hasTransitions) {
                // A/B roll: even clips on lane 0 (above lane 1), odd clips on lane 1 (bottom).
                for (lane in 0..1) {
                    val builder = EditedMediaItemSequence.Builder(laneTracks)
                    for (segment in plan.laneSegments(lane)) {
                        when (segment) {
                            is LaneSegment.Gap -> builder.addGap(segment.durationUs)
                            is LaneSegment.Clip -> {
                                val i = segment.itemIndex
                                val item = plan.items[i]
                                val render = ClipRenderEffect(looks[i], background, plan.width, plan.height)
                                val audio = if (item.isImage || item.muted) {
                                    emptyList()
                                } else {
                                    listOf(AudioEnvelopeProcessor(mainAudio[i]))
                                }
                                builder.addItem(editedItem(item, plan.frameRate, render, audio))
                            }
                        }
                    }
                    sequences.add(builder.build())
                }
            } else {
                val builder = EditedMediaItemSequence.Builder(laneTracks)
                for (segment in plan.mainSingleSegments()) {
                    when (segment) {
                        is LaneSegment.Gap -> builder.addGap(segment.durationUs)
                        is LaneSegment.Clip -> {
                            val i = segment.itemIndex
                            val item = plan.items[i]
                            val render = ClipRenderEffect(looks[i], background, plan.width, plan.height)
                            val audio = if (item.isImage || item.muted) {
                                emptyList()
                            } else {
                                listOf(AudioEnvelopeProcessor(mainAudio[i]))
                            }
                            builder.addItem(
                                editedItem(item, plan.frameRate, render, audioProcessors = audio),
                            )
                        }
                    }
                }
                sequences.add(builder.build())
            }
        }

        if (plan.trailingBlankUs > 0L && blankFrameUri != null) {
            val builder = EditedMediaItemSequence.Builder(setOf(C.TRACK_TYPE_VIDEO))
            if (plan.visualMediaDurationUs > 0L) {
                builder.addGap(plan.visualMediaDurationUs)
            }
            builder.addItem(
                trailingBlankItem(
                    blankFrameUri,
                    startUs = plan.visualMediaDurationUs,
                    durationUs = plan.trailingBlankUs,
                    frameRate = plan.frameRate,
                    background = background,
                    width = plan.width,
                    height = plan.height,
                ),
            )
            sequences.add(builder.build())
        }

        appendAudioSequences(sequences, plan, audioTrackEnvelopes)

        val composition = Composition.Builder(sequences)
            .setVideoCompositorSettings(CompositionCompositorSettings(plan))
            .setEffects(compositionEffects)
            .build()
        return ComposedPlan(
            composition = composition,
            looks = looks,
            background = background,
            overlayLooks = overlayLooks,
            texts = liveTexts,
            mainAudio = mainAudio,
            overlayAudio = overlayAudio,
            audioTrackEnvelopes = audioTrackEnvelopes,
        )
    }

    /** Appends one audio-only [EditedMediaItemSequence] per non-empty audio track. */
    private fun appendAudioSequences(
        sequences: MutableList<EditedMediaItemSequence>,
        plan: CompositionPlan,
        envelopes: List<List<LiveAudioEnvelope>>,
    ) {
        plan.audioTracks.forEachIndexed { t, track ->
            if (track.items.isEmpty()) return@forEachIndexed
            val builder = EditedMediaItemSequence.Builder(setOf(C.TRACK_TYPE_AUDIO))
            for (segment in track.segments(plan.durationUs)) {
                when (segment) {
                    is LaneSegment.Gap -> builder.addGap(segment.durationUs)
                    is LaneSegment.Clip -> {
                        val i = segment.itemIndex
                        val clip = track.items[i]
                        builder.addItem(editedAudioItem(clip, envelopes[t][i]))
                    }
                }
            }
            sequences.add(builder.build())
        }
    }

    private fun editedAudioItem(
        clip: PlannedAudioClip,
        liveEnvelope: LiveAudioEnvelope,
    ): EditedMediaItem {
        val media = MediaItem.Builder().setUri(clip.uri)
            .setClippingConfiguration(
                MediaItem.ClippingConfiguration.Builder()
                    .setStartPositionUs(clip.clipStartUs)
                    .setEndPositionUs(clip.clipEndUs)
                    .build(),
            )
        clip.mimeType?.let(media::setMimeType)
        return EditedMediaItem.Builder(media.build())
            .setDurationUs(clip.sourceDurationUs)
            .setRemoveVideo(true)
            .apply {
                if (clip.hasSpeedChange) {
                    setSpeed(SpeedParameters(ConstantSpeedProvider(clip.speed), clip.keepPitch))
                }
            }
            .setEffects(Effects(listOf(AudioEnvelopeProcessor(liveEnvelope)), emptyList()))
            .build()
    }

    /** Still item with 0 opacity so [ClipRenderEffect] paints only the canvas background. */
    private fun trailingBlankItem(
        blankFrameUri: String,
        startUs: Long,
        durationUs: Long,
        frameRate: Int,
        background: LiveBackground,
        width: Int,
        height: Int,
    ): EditedMediaItem {
        val blankStyle = ClipStyle(samples = listOf(TransformSample(0L, opacity = 0.0)))
        val blankPlanned = PlannedItem(
            uri = blankFrameUri,
            mimeType = "image/png",
            isImage = true,
            sourceDurationUs = durationUs,
            clipStartUs = 0L,
            clipEndUs = durationUs,
            style = blankStyle,
            muted = true,
        )
        val render = ClipRenderEffect(LiveClipLook(blankStyle, startUs), background, width, height)
        return editedItem(blankPlanned, frameRate, render, audioProcessors = emptyList())
    }

    private fun editedItem(
        item: PlannedItem,
        frameRate: Int,
        render: ClipRenderEffect,
        audioProcessors: List<AudioProcessor>,
    ): EditedMediaItem {
        val media = MediaItem.Builder().setUri(item.uri)
        item.mimeType?.let(media::setMimeType)
        if (item.isImage) {
            media.setImageDurationMs(item.imageDurationMs)
        } else {
            media.setClippingConfiguration(
                MediaItem.ClippingConfiguration.Builder()
                    .setStartPositionUs(item.clipStartUs)
                    .setEndPositionUs(item.clipEndUs)
                    .build(),
            )
        }
        return EditedMediaItem.Builder(media.build())
            .setDurationUs(item.sourceDurationUs)
            .apply { if (item.isImage) setFrameRate(frameRate) }
            .apply { if (item.muted && !item.isImage) setRemoveAudio(true) }
            .apply {
                if (item.hasSpeedChange) {
                    setSpeed(SpeedParameters(ItemSpeedProvider(item), item.keepPitch))
                }
            }
            .setEffects(Effects(if (item.muted) emptyList() else audioProcessors, listOf(render)))
            .build()
    }

    /** Equal-power audio fade-in / fade-out is handled inside [AudioEnvelopeProcessor]. */
}

/**
 * Keeps the output sized to the canvas (even when sequence 0 is inside a blank-frame gap) and
 * hides whichever sequence is currently in a gap so lower sequences shine through.
 */
@OptIn(UnstableApi::class)
internal class CompositionCompositorSettings(
    private val plan: CompositionPlan,
) : VideoCompositorSettings {
    override fun getOutputSize(inputSizes: List<Size>): Size = Size(plan.width, plan.height)

    override fun getOverlaySettings(inputId: Int, presentationTimeUs: Long): OverlaySettings =
        if (plan.isSequenceActiveAt(inputId, presentationTimeUs)) OPAQUE else HIDDEN

    private companion object {
        val OPAQUE = object : OverlaySettings {}
        val HIDDEN = object : OverlaySettings {
            override fun getAlphaScale(): Float = 0f
        }
    }
}

/**
 * Plays a clip at its constant speed or along its speed-curve steps (Flow).
 * Media3 passes source times measured from the clip's trim start.
 */
internal class ItemSpeedProvider(private val item: PlannedItem) : SpeedProvider {
    override fun getSpeed(timeUs: Long): Float = item.speedAt(timeUs)

    override fun getNextSpeedChangeTimeUs(timeUs: Long): Long =
        item.nextSpeedChangeUs(timeUs) ?: C.TIME_UNSET
}

/** Constant-speed provider for audio-track clips. */
internal class ConstantSpeedProvider(private val speed: Float) : SpeedProvider {
    override fun getSpeed(timeUs: Long): Float = speed

    override fun getNextSpeedChangeTimeUs(timeUs: Long): Long = C.TIME_UNSET
}
