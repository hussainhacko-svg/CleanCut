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
        transform: List<TransformSampleSpec> = listOf(TransformSampleSpec(0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0)),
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
        transform = transform,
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
            ),
        )
        assertFalse(textOnly.isEmpty)
        assertEquals(3_000_000L, textOnly.durationUs)
        assertEquals(3_000_000L, textOnly.trailingBlankUs)
    }
}
