package com.hussainhacko.cleancut.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TextLookTest {
    private fun textSpec(
        startUs: Long = 0L,
        durationUs: Long = 3_000_000L,
        text: String = "Hello",
        fontId: String = "manrope",
        fontAsset: String = "assets/fonts/manrope.ttf",
        boldFontAsset: String? = null,
        isVariableFont: Boolean = true,
        fontSize: Double = 0.08,
        colorArgb: Long = 0xFFFFFFFFL,
        bold: Boolean = false,
        italic: Boolean = false,
        underline: Boolean = false,
        alignment: SpecTextAlignment = SpecTextAlignment.CENTER,
        letterSpacing: Double = 0.0,
        lineHeight: Double = 1.2,
        gradientStartArgb: Long? = null,
        gradientEndArgb: Long? = null,
        gradientAngleDegrees: Double = 0.0,
        strokes: List<TextStrokeSpec> = emptyList(),
        shadows: List<TextShadowSpec> = emptyList(),
        boxColorArgb: Long? = null,
        boxPadding: Double = 0.0,
        boxCornerRadius: Double = 0.0,
        transform: List<TransformSampleSpec> = listOf(TransformSampleSpec(0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0)),
        reveal: List<TextRevealSampleSpec> = emptyList(),
    ) = TextClipSpec(
        startUs = startUs,
        durationUs = durationUs,
        text = text,
        fontId = fontId,
        fontAsset = fontAsset,
        boldFontAsset = boldFontAsset,
        isVariableFont = isVariableFont,
        fontSize = fontSize,
        colorArgb = colorArgb,
        bold = bold,
        italic = italic,
        underline = underline,
        alignment = alignment,
        letterSpacing = letterSpacing,
        lineHeight = lineHeight,
        gradientStartArgb = gradientStartArgb,
        gradientEndArgb = gradientEndArgb,
        gradientAngleDegrees = gradientAngleDegrees,
        strokes = strokes,
        shadows = shadows,
        boxColorArgb = boxColorArgb,
        boxPadding = boxPadding,
        boxCornerRadius = boxCornerRadius,
        transform = transform,
        reveal = reveal,
    )

    private fun videoClip(durationUs: Long = 5_000_000L) = ClipSpec(
        "content://v",
        SpecMediaKind.VIDEO,
        durationUs,
        0L,
        durationUs,
        1.0,
        true,
        emptyList(),
        styleSpec(),
        null,
        false,
    )

    @Test
    fun `PlannedTextStyle clamps bounds and detects Arabic script`() {
        val clamped = PlannedTextStyle.of(
            textSpec(fontSize = 5.0, letterSpacing = -9.0, lineHeight = 99.0),
        )
        assertEquals(PlannedTextStyle.MAX_FONT_SIZE, clamped.fontSize, 1e-6)
        assertEquals(PlannedTextStyle.MIN_LETTER_SPACING, clamped.letterSpacing, 1e-6)
        assertEquals(PlannedTextStyle.MAX_LINE_HEIGHT, clamped.lineHeight, 1e-6)

        assertTrue(PlannedTextStyle.containsArabic("مرحبا بالعالم"))
        assertTrue(PlannedTextStyle.containsArabic("CleanCut مرحبا"))
        assertFalse(PlannedTextStyle.containsArabic("CleanCut 2026"))
    }

    @Test
    fun `PlannedTextClip checks active time and interpolates transform samples`() {
        val clip = requireNotNull(
            PlannedTextClip.of(
                textSpec(
                    startUs = 1_000_000L,
                    durationUs = 2_000_000L,
                    transform = listOf(
                        TransformSampleSpec(0L, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0),
                        TransformSampleSpec(2_000_000L, 0.4, -0.2, 2.0, 90.0, 1.0, 0.0),
                    ),
                ),
            ),
        )
        assertFalse(clip.isActiveAt(999_999L, 5_000_000L))
        assertTrue(clip.isActiveAt(1_000_000L, 5_000_000L))
        assertTrue(clip.isActiveAt(2_999_999L, 5_000_000L))
        assertFalse(clip.isActiveAt(3_000_000L, 5_000_000L))

        // Holds final frame at composition end when clip reaches totalDurationUs.
        assertTrue(clip.isActiveAt(3_000_000L, 3_000_000L))

        val mid = clip.transformAt(1_000_000L)
        assertEquals(0.2, mid.x, 1e-6)
        assertEquals(-0.1, mid.y, 1e-6)
        assertEquals(1.5, mid.scale, 1e-6)
        assertEquals(45.0, mid.rotation, 1e-6)
        assertEquals(0.5, mid.opacity, 1e-6)

        assertNull(PlannedTextClip.of(textSpec(durationUs = 0L)))
    }

    @Test
    fun `textQuadNdcVertices maps centered and rotated quads accurately`() {
        val centered = textQuadNdcVertices(
            boxWidthPx = 200.0,
            boxHeightPx = 100.0,
            canvasWidth = 400,
            canvasHeight = 200,
            sample = TransformSample.IDENTITY,
        )
        // TL=(-0.5, 0.5), BL=(-0.5, -0.5), TR=(0.5, 0.5), BR=(0.5, -0.5)
        assertEquals(-0.5f, centered[0], 1e-5f)
        assertEquals(0.5f, centered[1], 1e-5f)
        assertEquals(-0.5f, centered[2], 1e-5f)
        assertEquals(-0.5f, centered[3], 1e-5f)
        assertEquals(0.5f, centered[4], 1e-5f)
        assertEquals(0.5f, centered[5], 1e-5f)
        assertEquals(0.5f, centered[6], 1e-5f)
        assertEquals(-0.5f, centered[7], 1e-5f)

        // 90 deg clockwise on square canvas: TL (-w/2, -h/2) -> (+h/2, -w/2)
        val rotated = textQuadNdcVertices(
            boxWidthPx = 200.0,
            boxHeightPx = 100.0,
            canvasWidth = 400,
            canvasHeight = 400,
            sample = TransformSample(0L, rotation = 90.0),
        )
        assertEquals(0.25f, rotated[0], 1e-5f)
        assertEquals(0.5f, rotated[1], 1e-5f)
    }

    @Test
    fun `CompositionPlan keeps structureKey stable for in-range text edits and handles trailing blank`() {
        val base = CompositionPlan.of(
            CompositionSpec(
                clips = listOf(videoClip(5_000_000L)),
                canvasWidth = 720,
                canvasHeight = 1280,
                frameRate = 30,
                background = backgroundSpec(),
                overlayTracks = emptyList(),
                textTracks = listOf(TextTrackSpec(listOf(textSpec(startUs = 0L, durationUs = 3_000_000L, text = "One")))),
                audioTracks = emptyList(),
            ),
        )
        val edited = CompositionPlan.of(
            CompositionSpec(
                clips = listOf(videoClip(5_000_000L)),
                canvasWidth = 720,
                canvasHeight = 1280,
                frameRate = 30,
                background = backgroundSpec(),
                overlayTracks = emptyList(),
                textTracks = listOf(TextTrackSpec(listOf(textSpec(startUs = 1_000_000L, durationUs = 4_000_000L, text = "مرحبا")))),
                audioTracks = emptyList(),
            ),
        )
        assertEquals(5_000_000L, base.durationUs)
        assertEquals(0L, base.trailingBlankUs)
        assertEquals(base.structureKey, edited.structureKey)

        // Text extending past video duration adds trailingBlankUs and changes structureKey.
        val extended = CompositionPlan.of(
            CompositionSpec(
                clips = listOf(videoClip(5_000_000L)),
                canvasWidth = 720,
                canvasHeight = 1280,
                frameRate = 30,
                background = backgroundSpec(),
                overlayTracks = emptyList(),
                textTracks = listOf(TextTrackSpec(listOf(textSpec(startUs = 4_000_000L, durationUs = 3_000_000L)))),
                audioTracks = emptyList(),
            ),
        )
        assertEquals(7_000_000L, extended.durationUs)
        assertEquals(2_000_000L, extended.trailingBlankUs)
        assertNotEquals(base.structureKey, extended.structureKey)

        // Text-only project is valid (not empty) with trailingBlankUs == durationUs.
        val textOnly = CompositionPlan.of(
            CompositionSpec(
                clips = emptyList(),
                canvasWidth = 720,
                canvasHeight = 1280,
                frameRate = 30,
                background = backgroundSpec(),
                overlayTracks = emptyList(),
                textTracks = listOf(TextTrackSpec(listOf(textSpec(startUs = 0L, durationUs = 3_000_000L)))),
                audioTracks = emptyList(),
            ),
        )
        assertFalse(textOnly.isEmpty)
        assertEquals(3_000_000L, textOnly.durationUs)
        assertEquals(3_000_000L, textOnly.trailingBlankUs)
    }
    @Test
    fun `8B effects map from the spec and clamp bad values`() {
        val style = PlannedTextStyle.of(
            textSpec(
                gradientStartArgb = 0xFFFFFFFFL,
                gradientEndArgb = 0xFF000000L,
                gradientAngleDegrees = 90.0,
                strokes = listOf(
                    TextStrokeSpec(0xFF000000L, 0.1),
                    TextStrokeSpec(0xFFFF0000L, 9.0),
                    TextStrokeSpec(0xFF00FF00L, 0.0),
                    TextStrokeSpec(0xFF0000FFL, Double.NaN),
                ),
                shadows = List(6) { TextShadowSpec(0x99000000L, 2.0, 45.0, -1.0) },
                boxColorArgb = 0xCC000000L,
                boxPadding = 5.0,
                boxCornerRadius = 0.2,
            ),
        )
        assertEquals(PlannedTextGradient(-1, 0xFF000000.toInt(), 90.0), style.gradient)
        // Zero / NaN widths are dropped; huge widths clamp.
        assertEquals(listOf(0.1, PlannedTextStyle.MAX_STROKE_WIDTH), style.strokes.map { it.width })
        assertEquals(PlannedTextStyle.MAX_SHADOWS, style.shadows.size)
        assertEquals(PlannedTextStyle.MAX_SHADOW_DISTANCE, style.shadows[0].distance, 1e-9)
        assertEquals(0.0, style.shadows[0].blur, 1e-9)
        assertEquals(PlannedTextStyle.MAX_BOX_PADDING, style.box?.padding ?: -1.0, 1e-9)
    }

    @Test
    fun `no gradient without both colors, no box without a color`() {
        val style = PlannedTextStyle.of(textSpec(gradientStartArgb = 0xFFFFFFFFL, boxPadding = 0.5))
        assertNull(style.gradient)
        assertNull(style.box)
        assertEquals(0.0, style.effectMarginEm(), 1e-9)
    }

    @Test
    fun `strokes stack outward`() {
        val style = PlannedTextStyle(
            strokes = listOf(PlannedTextStroke(0, 0.1), PlannedTextStroke(0, 0.05), PlannedTextStroke(0, 0.2)),
        )
        assertEquals(0.1, style.strokeExtentEm(0), 1e-9)
        assertEquals(0.15, style.strokeExtentEm(1), 1e-9)
        assertEquals(0.35, style.totalStrokeEm, 1e-9)
        assertEquals(0.0, PlannedTextStyle().totalStrokeEm, 1e-9)
    }

    @Test
    fun `effect margin covers strokes, shadow offset plus blur spread, and stroked box padding`() {
        val shadow = PlannedTextShadow(0, distance = 0.2, angleDegrees = 0.0, blur = 0.1)
        val style = PlannedTextStyle(strokes = listOf(PlannedTextStroke(0, 0.1)), shadows = listOf(shadow))
        assertEquals(0.1 + 0.2 + 0.1 * PlannedTextStyle.BLUR_SPREAD_FACTOR, style.effectMarginEm(), 1e-9)
        assertEquals(0.1 + 0.9, style.copy(box = PlannedTextBox(0, 0.9, 0.0)).effectMarginEm(), 1e-9)
    }

    @Test
    fun `shadow offset follows its angle with y down`() {
        val (dx, dy) = PlannedTextShadow(0, 0.1, 90.0, 0.0).offsetEm()
        assertEquals(0.0, dx, 1e-9)
        assertEquals(0.1, dy, 1e-9)
    }

    @Test
    fun `gradient end points span the box along the angle`() {
        val horizontal = PlannedTextGradient(0, 0, 0.0).endPoints(200.0, 100.0)
        assertEquals(listOf(0.0, 50.0, 200.0, 50.0), horizontal.map { Math.round(it * 1e6) / 1e6 })
        val vertical = PlannedTextGradient(0, 0, 90.0).endPoints(200.0, 100.0)
        assertEquals(listOf(100.0, 0.0, 100.0, 100.0), vertical.map { Math.round(it * 1e6) / 1e6 })
        // 45 degrees reaches the box corners' projection on the diagonal.
        val diag = PlannedTextGradient(0, 0, 45.0).endPoints(100.0, 100.0)
        assertEquals(0.0, diag[0], 1e-9)
        assertEquals(100.0, diag[3], 1e-9)
    }

    @Test
    fun `effects take part in the texture cache key`() {
        val base = PlannedTextStyle.of(textSpec())
        val stroked = PlannedTextStyle.of(textSpec(strokes = listOf(TextStrokeSpec(0xFF000000L, 0.1))))
        assertNotEquals(base, stroked)
        assertEquals(stroked, PlannedTextStyle.of(textSpec(strokes = listOf(TextStrokeSpec(0xFF000000L, 0.1)))))
    }
}
