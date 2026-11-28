package com.hussainhacko.cleancut.engine

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.OverlaySettings
import androidx.media3.common.SpeedParameters
import androidx.media3.common.VideoCompositorSettings
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.DefaultGainProvider
import androidx.media3.common.audio.GainProcessor
import androidx.media3.common.audio.SpeedProvider
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects

/** A built composition plus the handles that change its looks without a rebuild. */
class ComposedPlan(
    val composition: Composition,
    /** One per main-track plan item, in order. */
    val looks: List<LiveClipLook>,
    val background: LiveBackground,
    /** One list per overlay track, one handle per placed overlay item, in order. */
    val overlayLooks: List<List<LiveClipLook>> = emptyList(),
    /** Composition-wide live text tracks. */
    val texts: LiveTextLayers = LiveTextLayers(),
) {
    /**
     * Swaps in the looks, transition types, and text tracks of [plan], which must have the same
     * structure (see [CompositionPlan.structureKey]) as the plan this was built from.
     */
    fun updateLooks(plan: CompositionPlan) {
        background.background = plan.background
        plan.items.forEachIndexed { i, item ->
            looks[i].style = item.style
            looks[i].transitions = plan.clipTransitionsFor(i)
        }
        plan.overlayTracks.forEachIndexed { t, track ->
            track.items.forEachIndexed { i, placed ->
                overlayLooks[t][i].style = placed.item.style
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
        val overlayLooks = plan.overlayTracks.map { track ->
            track.items.map { placed ->
                LiveClipLook(placed.item.style, placed.startUs)
            }
        }

        if (!plan.isMultiSequence) {
            val items = plan.items.mapIndexed { i, item ->
                val render = ClipRenderEffect(looks[i], background, plan.width, plan.height)
                editedItem(item, plan.frameRate, render, audioProcessors = emptyList())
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
            require(items.isNotEmpty()) { "Text-only composition requires a blankFrameUri" }
            // Single-sequence fast path: stills/muted clips padded with silence so audio stays aligned.
            val sequence = EditedMediaItemSequence.Builder(items)
                .experimentalSetForceAudioTrack(plan.needsSilentAudio)
                .build()
            val composition = Composition.Builder(sequence)
                .setEffects(compositionEffects)
                .build()
            return ComposedPlan(composition, looks, background, texts = liveTexts)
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
                        builder.addItem(
                            editedItem(placed.item, plan.frameRate, render, audioProcessors = emptyList()),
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
                                val audio = audioCrossfadeProcessors(
                                    item,
                                    inOverlapUs = plan.overlapBefore(i),
                                    outOverlapUs = plan.overlapAfter(i),
                                )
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
                            builder.addItem(
                                editedItem(item, plan.frameRate, render, audioProcessors = emptyList()),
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

        val composition = Composition.Builder(sequences)
            .setVideoCompositorSettings(CompositionCompositorSettings(plan))
            .setEffects(compositionEffects)
            .build()
        return ComposedPlan(composition, looks, background, overlayLooks, liveTexts)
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

    /** Equal-power audio fade-in / fade-out across transition overlaps on a video clip. */
    private fun audioCrossfadeProcessors(
        item: PlannedItem,
        inOverlapUs: Long,
        outOverlapUs: Long,
    ): List<AudioProcessor> {
        if (item.isImage || item.muted || (inOverlapUs <= 1L && outOverlapUs <= 1L)) return emptyList()
        val builder = DefaultGainProvider.Builder(1.0f)
        if (inOverlapUs > 1L) {
            builder.addFadeAt(0L, inOverlapUs, DefaultGainProvider.FADE_IN_EQUAL_POWER)
        }
        if (outOverlapUs > 1L) {
            val fadeOutStart = (item.timelineDurationUs - outOverlapUs).coerceAtLeast(0L)
            builder.addFadeAt(fadeOutStart, outOverlapUs, DefaultGainProvider.FADE_OUT_EQUAL_POWER)
        }
        return listOf(GainProcessor(builder.build()))
    }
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
