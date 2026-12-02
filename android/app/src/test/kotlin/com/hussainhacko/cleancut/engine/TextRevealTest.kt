package com.hussainhacko.cleancut.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TextRevealTest {
    private fun sample(t: Long, lo: Double, hi: Double, unit: RevealUnit = RevealUnit.GRAPHEME, soft: Double = 0.0) =
        RevealSample(t, unit, lo, hi, soft)

    @Test
    fun `no samples means fully visible`() {
        assertNull(revealWindowAt(emptyList(), 100L))
    }

    @Test
    fun `interpolates within a unit and holds outside`() {
        val samples = listOf(sample(0, 0.0, 0.0), sample(1_000, 0.0, 1.0))
        assertEquals(0.5, revealWindowAt(samples, 500)!!.hi, 1e-9)
        assertEquals(0.0, revealWindowAt(samples, -10)!!.hi, 1e-9)
        assertEquals(1.0, revealWindowAt(samples, 5_000)!!.hi, 1e-9)
    }

    @Test
    fun `holds the earlier sample when the unit changes`() {
        val samples = listOf(
            sample(0, 0.0, 1.0, RevealUnit.GRAPHEME),
            sample(1_000, 0.0, 0.0, RevealUnit.WIPE),
        )
        val w = revealWindowAt(samples, 999)!!
        assertEquals(RevealUnit.GRAPHEME, w.unit)
        assertEquals(1.0, w.hi, 1e-9)
    }

    @Test
    fun `bridge samples are sanitized and sorted`() {
        val specs = listOf(
            TextRevealSampleSpec(2_000, SpecRevealUnit.WORD, 0.0, Double.NaN, 5.0),
            TextRevealSampleSpec(0, SpecRevealUnit.WIPE, -1.0, 0.5, 0.1),
        )
        val parsed = RevealSample.listOf(specs)
        assertEquals(listOf(0L, 2_000L), parsed.map { it.timeUs })
        assertEquals(RevealUnit.WIPE, parsed[0].unit)
        assertEquals(0.0, parsed[0].lo, 1e-9)
        assertEquals(2.0, parsed[1].hi, 1e-9)
        assertEquals(1.0, parsed[1].softness, 1e-9)
    }

    @Test
    fun `discrete units get centered global reading order across lines`() {
        val lines = orderLinesOf(
            listOf(
                LineUnits(0f, 10f, rtl = false, smooth = false, units = listOf(0f to 5f, 6f to 10f)),
                LineUnits(10f, 20f, rtl = false, smooth = false, units = listOf(0f to 5f, 6f to 10f)),
            ),
        )
        assertEquals(0.125, orderAt(lines, 2f, 5f)!!, 1e-9)
        assertEquals(0.375, orderAt(lines, 8f, 5f)!!, 1e-9)
        assertEquals(0.625, orderAt(lines, 2f, 15f)!!, 1e-9)
        assertEquals(0.875, orderAt(lines, 8f, 15f)!!, 1e-9)
    }

    @Test
    fun `rtl discrete units read right to left symmetrically`() {
        // Logical order: first unit is drawn on the right.
        val lines = orderLinesOf(
            listOf(LineUnits(0f, 10f, rtl = true, smooth = false, units = listOf(6f to 10f, 0f to 5f))),
        )
        assertEquals(0.25, orderAt(lines, 8f, 5f)!!, 1e-9)
        assertEquals(0.75, orderAt(lines, 2f, 5f)!!, 1e-9)
        // Single-unit text is centered at 0.5 (no full-duration dead zone on Out).
        val single = orderLinesOf(
            listOf(LineUnits(0f, 10f, rtl = false, smooth = false, units = listOf(0f to 10f))),
        )
        assertEquals(0.5, orderAt(single, 5f, 5f)!!, 1e-9)
    }

    @Test
    fun `arabic lines wipe smoothly right to left within their slice`() {
        val lines = orderLinesOf(
            listOf(
                LineUnits(0f, 10f, rtl = true, smooth = true, units = listOf(50f to 100f, 0f to 50f)),
                LineUnits(10f, 20f, rtl = false, smooth = false, units = listOf(0f to 10f, 10f to 20f)),
            ),
        )
        // Line 1 holds units 0..1 of 4: right edge 0, left edge 0.5, smooth in between.
        assertEquals(0.0, orderAt(lines, 100f, 5f)!!, 1e-9)
        assertEquals(0.25, orderAt(lines, 50f, 5f)!!, 1e-9)
        assertEquals(0.5, orderAt(lines, 0f, 5f)!!, 1e-9)
        // Line 2 continues past 0.5 with centered units (2.5/4 and 3.5/4).
        assertEquals(0.625, orderAt(lines, 5f, 15f)!!, 1e-9)
        assertEquals(0.875, orderAt(lines, 15f, 15f)!!, 1e-9)
    }

    @Test
    fun `pixels outside units take the nearest unit`() {
        val lines = orderLinesOf(
            listOf(LineUnits(10f, 20f, rtl = false, smooth = false, units = listOf(10f to 20f, 30f to 40f))),
        )
        assertEquals(0.25, orderAt(lines, 0f, 0f)!!, 1e-9) // above-left padding
        assertEquals(0.75, orderAt(lines, 60f, 30f)!!, 1e-9) // below-right padding
        assertEquals(0.75, orderAt(lines, 27f, 15f)!!, 1e-9) // gap, nearer the second unit
    }

    @Test
    fun `empty text has no order lines`() {
        assertTrue(orderLinesOf(listOf(LineUnits(0f, 1f, false, false, emptyList()))).isEmpty())
        assertNull(orderAt(emptyList(), 0f, 0f))
    }

    @Test
    fun `order map packs 16 bit grapheme and word orders`() {
        val graphemes = orderLinesOf(
            listOf(LineUnits(0f, 2f, false, false, List(300) { it.toFloat() to it + 1f })),
        )
        val words = orderLinesOf(listOf(LineUnits(0f, 2f, false, false, listOf(0f to 150f, 150f to 300f))))
        val bytes = buildOrderMap(300, 2, graphemes, words)
        // 300 units stay distinct (beyond 8-bit precision).
        val g299 = unpackOrder(bytes[299 * 4], bytes[299 * 4 + 1])
        val g298 = unpackOrder(bytes[298 * 4], bytes[298 * 4 + 1])
        assertEquals(299.5 / 300.0, g299, 1e-4)
        assertTrue(g299 > g298)
        assertEquals(0.75, unpackOrder(bytes[200 * 4 + 2], bytes[200 * 4 + 3]), 1e-4)
    }

    @Test
    fun `fast buildOrderMap matches orderAt at every pixel including overlapping and smooth lines`() {
        val graphemes = listOf(
            // Smooth RTL Arabic line
            OrderLine(2f, 12f, listOf(OrderSegment(5f, 35f, 0.5, 0.0))),
            // Overlapping discrete segments (e.g. negative letter spacing)
            OrderLine(
                14f,
                24f,
                listOf(
                    OrderSegment(4f, 16f, 0.6, 0.6),
                    OrderSegment(12f, 24f, 0.8, 0.8),
                    OrderSegment(28f, 36f, 0.9, 0.9),
                ),
            ),
        )
        val words = orderLinesOf(
            listOf(
                LineUnits(2f, 12f, rtl = true, smooth = false, units = listOf(20f to 35f, 5f to 18f)),
                LineUnits(14f, 24f, rtl = false, smooth = false, units = listOf(4f to 24f, 28f to 36f)),
            ),
        )
        val w = 40
        val h = 28
        val bytes = buildOrderMap(w, h, graphemes, words)
        for (y in 0 until h) {
            for (x in 0 until w) {
                val i = (y * w + x) * 4
                val expectedG = packOrder(orderAt(graphemes, x + 0.5f, y + 0.5f) ?: 0.0)
                val expectedW = packOrder(orderAt(words, x + 0.5f, y + 0.5f) ?: 0.0)
                assertEquals("g at ($x,$y)", (expectedG ushr 8).toByte(), bytes[i])
                assertEquals("g lo at ($x,$y)", (expectedG and 0xFF).toByte(), bytes[i + 1])
                assertEquals("w at ($x,$y)", (expectedW ushr 8).toByte(), bytes[i + 2])
                assertEquals("w lo at ($x,$y)", (expectedW and 0xFF).toByte(), bytes[i + 3])
            }
        }
    }

    @Test
    fun `word spans skip whitespace`() {
        assertEquals(listOf(0 to 5, 6 to 11), wordSpans("Hello world\n", 0, 12))
        assertEquals(listOf(2 to 4), wordSpans("  ab  ", 0, 6))
        assertTrue(wordSpans("   ", 0, 3).isEmpty())
    }

    @Test
    fun `fully open and closed windows`() {
        assertTrue(sample(0, 0.0, 1.0).isFullyOpen)
        assertTrue(sample(0, 0.0, 1.3, soft = 0.3).isFullyOpen)
        assertTrue(!sample(0, 0.0, 1.2, soft = 0.3).isFullyOpen)
        assertTrue(sample(0, 0.0, 0.0).isFullyClosed)
        assertTrue(sample(0, 1.3, 1.3, soft = 0.3).isFullyClosed)
        assertTrue(!sample(0, 0.0, 0.5).isFullyClosed)
    }
}
