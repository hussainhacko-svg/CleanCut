package com.hussainhacko.cleancut.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** One outline ring; [width] is a fraction of the font size (Phase 8B). */
data class PlannedTextStroke(val colorArgb: Int, val width: Double)

/**
 * One drop shadow (Phase 8B). [distance] and [blur] are fractions of the font size;
 * [angleDegrees] is the offset direction (0 = right, 90 = down).
 */
data class PlannedTextShadow(
    val colorArgb: Int,
    val distance: Double,
    val angleDegrees: Double,
    val blur: Double,
) {
    /** Offset in font-size units (x right, y down). */
    fun offsetEm(): Pair<Double, Double> {
        val rad = angleDegrees * PI / 180.0
        return Pair(distance * cos(rad), distance * sin(rad))
    }
}

/** Two-color linear gradient fill (Phase 8B). */
data class PlannedTextGradient(val startArgb: Int, val endArgb: Int, val angleDegrees: Double) {
    /**
     * End points `(x0, y0, x1, y1)` of the gradient line across a [width]×[height] box (y down),
     * through its center, long enough that the end colors land on the box's extreme corners.
     */
    fun endPoints(width: Double, height: Double): DoubleArray {
        val rad = angleDegrees * PI / 180.0
        val dx = cos(rad)
        val dy = sin(rad)
        val half = abs(width * 0.5 * dx) + abs(height * 0.5 * dy)
        val cx = width * 0.5
        val cy = height * 0.5
        return doubleArrayOf(cx - dx * half, cy - dy * half, cx + dx * half, cy + dy * half)
    }
}

/** Background box behind the whole text block (Phase 8B); sizes in font-size units. */
data class PlannedTextBox(val colorArgb: Int, val padding: Double, val cornerRadius: Double)

/** Horizontal visual alignment of lines within a text layer (Phase 8A). */
enum class TextAlignmentMode { LEFT, CENTER, RIGHT }

/**
 * Pure-Kotlin style description of a text clip (Phase 8A).
 * Used as the bitmap/texture cache key along with [text] and canvas size.
 */
data class PlannedTextStyle(
    val fontId: String = "manrope",
    val fontAsset: String = "assets/fonts/manrope.ttf",
    val boldFontAsset: String? = null,
    val isVariableFont: Boolean = true,
    /** Fraction of the canvas short side (`0.02..0.35`). */
    val fontSize: Double = 0.08,
    val colorArgb: Int = 0xFFFFFFFF.toInt(),
    val bold: Boolean = false,
    val italic: Boolean = false,
    val underline: Boolean = false,
    val alignment: TextAlignmentMode = TextAlignmentMode.CENTER,
    val letterSpacing: Double = 0.0,
    val lineHeight: Double = 1.2,
    val gradient: PlannedTextGradient? = null,
    /** Innermost first; each ring wraps the previous one. */
    val strokes: List<PlannedTextStroke> = emptyList(),
    val shadows: List<PlannedTextShadow> = emptyList(),
    val box: PlannedTextBox? = null,
) {
    /**
     * Outer edge of stroke ring [index] beyond the glyph outline, in font-size units
     * (the sum of the widths of rings `0..index`).
     */
    fun strokeExtentEm(index: Int): Double {
        var sum = 0.0
        for (i in 0..min(index, strokes.size - 1)) sum += strokes[i].width
        return sum
    }

    /** How far the outermost stroke reaches beyond the glyph outline, in font-size units. */
    val totalStrokeEm: Double get() = strokeExtentEm(strokes.size - 1)

    /**
     * Symmetric margin around the laid-out text that the box, strokes and shadows need, in
     * font-size units. Symmetric so the bitmap center stays on the text block's center.
     */
    fun effectMarginEm(): Double {
        var margin = totalStrokeEm
        for (shadow in shadows) {
            val (dx, dy) = shadow.offsetEm()
            // Skia BlurMaskFilter converts radius to sigma ≈ 0.577*r + 0.5, whose 3-sigma tail
            // reaches ~1.73*r; 2*r leaves headroom so bright glows never clip to a hard edge.
            val reach = totalStrokeEm + max(abs(dx), abs(dy)) + shadow.blur * BLUR_SPREAD_FACTOR
            margin = max(margin, reach)
        }
        box?.let { margin = max(margin, totalStrokeEm + it.padding) }
        return margin
    }

    /** Font size in canvas pixels for a [canvasWidth]×[canvasHeight] frame. */
    fun fontSizePx(canvasWidth: Int, canvasHeight: Int): Float =
        (fontSize * min(max(1, canvasWidth), max(1, canvasHeight))).toFloat().coerceAtLeast(8f)

    companion object {
        const val MIN_FONT_SIZE = 0.02
        const val MAX_FONT_SIZE = 0.35
        const val MIN_LETTER_SPACING = -0.1
        const val MAX_LETTER_SPACING = 0.5
        const val MIN_LINE_HEIGHT = 0.8
        const val MAX_LINE_HEIGHT = 2.5
        const val MAX_STROKES = 4
        const val MAX_SHADOWS = 4
        const val MAX_STROKE_WIDTH = 0.3
        const val MAX_SHADOW_DISTANCE = 0.5
        const val MAX_SHADOW_BLUR = 0.5
        const val MAX_BOX_PADDING = 1.0
        const val MAX_BOX_RADIUS = 1.0
        const val BLUR_SPREAD_FACTOR = 2.0

        fun of(spec: TextClipSpec): PlannedTextStyle = PlannedTextStyle(
            fontId = spec.fontId.ifEmpty { "manrope" },
            fontAsset = spec.fontAsset.ifEmpty { "assets/fonts/manrope.ttf" },
            boldFontAsset = spec.boldFontAsset?.takeIf { it.isNotEmpty() },
            isVariableFont = spec.isVariableFont,
            fontSize = finite(spec.fontSize, 0.08).coerceIn(MIN_FONT_SIZE, MAX_FONT_SIZE),
            colorArgb = spec.colorArgb.toInt(),
            bold = spec.bold,
            italic = spec.italic,
            underline = spec.underline,
            alignment = when (spec.alignment) {
                SpecTextAlignment.LEFT -> TextAlignmentMode.LEFT
                SpecTextAlignment.CENTER -> TextAlignmentMode.CENTER
                SpecTextAlignment.RIGHT -> TextAlignmentMode.RIGHT
            },
            letterSpacing = finite(spec.letterSpacing, 0.0).coerceIn(MIN_LETTER_SPACING, MAX_LETTER_SPACING),
            lineHeight = finite(spec.lineHeight, 1.2).coerceIn(MIN_LINE_HEIGHT, MAX_LINE_HEIGHT),
            gradient = gradientOf(spec),
            strokes = spec.strokes.take(MAX_STROKES).mapNotNull { s ->
                val w = finite(s.width, 0.0).coerceIn(0.0, MAX_STROKE_WIDTH)
                if (w <= 0.0) null else PlannedTextStroke(s.colorArgb.toInt(), w)
            },
            shadows = spec.shadows.take(MAX_SHADOWS).map { s ->
                PlannedTextShadow(
                    colorArgb = s.colorArgb.toInt(),
                    distance = finite(s.distance, 0.0).coerceIn(0.0, MAX_SHADOW_DISTANCE),
                    angleDegrees = finite(s.angleDegrees, 0.0),
                    blur = finite(s.blur, 0.0).coerceIn(0.0, MAX_SHADOW_BLUR),
                )
            },
            box = spec.boxColorArgb?.let {
                PlannedTextBox(
                    colorArgb = it.toInt(),
                    padding = finite(spec.boxPadding, 0.0).coerceIn(0.0, MAX_BOX_PADDING),
                    cornerRadius = finite(spec.boxCornerRadius, 0.0).coerceIn(0.0, MAX_BOX_RADIUS),
                )
            },
        )

        private fun gradientOf(spec: TextClipSpec): PlannedTextGradient? {
            val start = spec.gradientStartArgb ?: return null
            val end = spec.gradientEndArgb ?: return null
            return PlannedTextGradient(start.toInt(), end.toInt(), finite(spec.gradientAngleDegrees, 0.0))
        }

        /**
         * Whether [text] contains any Arabic script code point. When true, extra letter-spacing
         * is suppressed during rasterization so cursive Arabic connections never split apart.
         */
        fun containsArabic(text: String): Boolean {
            for (ch in text) {
                val c = ch.code
                if (c in 0x0600..0x06FF ||
                    c in 0x0750..0x077F ||
                    c in 0x08A0..0x08FF ||
                    c in 0xFB50..0xFDFF ||
                    c in 0xFE70..0xFEFF
                ) {
                    return true
                }
            }
            return false
        }

        private fun finite(v: Double, fallback: Double) = if (v.isFinite()) v else fallback
    }
}

/** One text clip placed on a text track at timeline [startUs] for [durationUs]. */
data class PlannedTextClip(
    val startUs: Long,
    val durationUs: Long,
    val text: String,
    val style: PlannedTextStyle = PlannedTextStyle(),
    /** Sorted by clip-relative time, never empty; one sample = constant. */
    val samples: List<TransformSample> = listOf(TransformSample.IDENTITY),
    /** Reveal windows (Phase 8C), sorted by clip-relative time; empty = fully visible. */
    val reveal: List<RevealSample> = emptyList(),
) {
    /** Timeline end (exclusive) in microseconds. */
    val endUs: Long get() = startUs + durationUs

    /** Whether this clip should be drawn at composition timestamp [presentationTimeUs]. */
    fun isActiveAt(presentationTimeUs: Long, totalDurationUs: Long): Boolean {
        if (text.isBlank()) return false
        if (presentationTimeUs >= totalDurationUs && totalDurationUs > 0L) {
            return endUs >= totalDurationUs
        }
        return presentationTimeUs >= startUs && presentationTimeUs < endUs
    }

    /** Interpolated transform at clip-relative [clipTimeUs]. */
    fun transformAt(clipTimeUs: Long): TransformSample {
        val first = samples.first()
        if (samples.size == 1 || clipTimeUs <= first.timeUs) return first
        val last = samples.last()
        if (clipTimeUs >= last.timeUs) return last
        var lo = 0
        var hi = samples.size - 1
        while (hi - lo > 1) {
            val mid = (lo + hi) ushr 1
            if (samples[mid].timeUs <= clipTimeUs) lo = mid else hi = mid
        }
        val a = samples[lo]
        val b = samples[hi]
        val t = (clipTimeUs - a.timeUs).toDouble() / (b.timeUs - a.timeUs)
        return a.lerp(b, t, clipTimeUs)
    }

    /** Reveal window at clip-relative [clipTimeUs], or null when fully visible. */
    fun revealAt(clipTimeUs: Long): RevealSample? = revealWindowAt(reveal, clipTimeUs)

    companion object {
        fun of(spec: TextClipSpec): PlannedTextClip? {
            if (spec.durationUs <= 0L) return null
            val samples = spec.transform
                .map {
                    TransformSample(
                        timeUs = it.timeUs,
                        x = finite(it.x, 0.0).coerceIn(-4.0, 4.0),
                        y = finite(it.y, 0.0).coerceIn(-4.0, 4.0),
                        scale = finite(it.scale, 1.0).coerceIn(0.01, 100.0),
                        rotation = finite(it.rotation, 0.0),
                        opacity = finite(it.opacity, 1.0).coerceIn(0.0, 1.0),
                        blur = 0.0,
                    )
                }
                .sortedBy { it.timeUs }
                .distinctBy { it.timeUs }
                .ifEmpty { listOf(TransformSample.IDENTITY) }
            return PlannedTextClip(
                startUs = spec.startUs.coerceAtLeast(0L),
                durationUs = spec.durationUs,
                text = spec.text,
                style = PlannedTextStyle.of(spec),
                samples = samples,
                reveal = RevealSample.listOf(spec.reveal),
            )
        }

        private fun finite(v: Double, fallback: Double) = if (v.isFinite()) v else fallback
    }
}

/** One text track of non-overlapping text clips, sorted by start time. */
data class PlannedTextTrack(val items: List<PlannedTextClip>) {
    /** Timeline end of the latest text clip on this track. */
    val endUs: Long get() = items.maxOfOrNull { it.endUs } ?: 0L

    /** Active clip at composition timestamp [presentationTimeUs], or null. */
    fun activeClipAt(presentationTimeUs: Long, totalDurationUs: Long): PlannedTextClip? =
        items.firstOrNull { it.isActiveAt(presentationTimeUs, totalDurationUs) }
}

/**
 * Computes the 4 corner vertices in OpenGL NDC (`[-1, 1]`, y up) for a text quad of logical size
 * [boxWidthPx]×[boxHeightPx] placed on a [canvasWidth]×[canvasHeight] canvas with [sample].
 *
 * Returned order: top-left, bottom-left, top-right, bottom-right (for a `GL_TRIANGLE_STRIP`),
 * matching UVs `(0,0), (0,1), (1,0), (1,1)` where `v=0` is the top row of the uploaded bitmap.
 */
internal fun textQuadNdcVertices(
    boxWidthPx: Double,
    boxHeightPx: Double,
    canvasWidth: Int,
    canvasHeight: Int,
    sample: TransformSample,
): FloatArray {
    val w = max(1, canvasWidth).toDouble()
    val h = max(1, canvasHeight).toDouble()
    val cx = w * 0.5 + sample.x * w * 0.5
    val cy = h * 0.5 + sample.y * h * 0.5
    val halfW = boxWidthPx * sample.scale * 0.5
    val halfH = boxHeightPx * sample.scale * 0.5
    val rad = sample.rotation * PI / 180.0
    val c = cos(rad)
    val s = sin(rad)

    // Local corners in canvas pixel space (y down): TL, BL, TR, BR.
    val localX = doubleArrayOf(-halfW, -halfW, halfW, halfW)
    val localY = doubleArrayOf(-halfH, halfH, -halfH, halfH)
    val out = FloatArray(8)
    for (i in 0..3) {
        val px = cx + localX[i] * c - localY[i] * s
        val py = cy + localX[i] * s + localY[i] * c
        // Canvas pixels (y down) -> GL NDC (x in [-1, 1] right, y in [-1, 1] up).
        out[i * 2] = (px / w * 2.0 - 1.0).toFloat()
        out[i * 2 + 1] = (1.0 - py / h * 2.0).toFloat()
    }
    return out
}

/** Live handle to all text tracks of a composition, swappable without a player rebuild. */
class LiveTextLayers(
    tracks: List<PlannedTextTrack> = emptyList(),
    totalDurationUs: Long = 0L,
) {
    @Volatile
    var tracks: List<PlannedTextTrack> = tracks

    @Volatile
    var totalDurationUs: Long = totalDurationUs
}
