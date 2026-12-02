package com.hussainhacko.cleancut.engine

import kotlin.math.max
import kotlin.math.roundToInt

/**
 * What a text reveal uncovers one step at a time (Phase 8C). [shaderMode] is the value the text
 * shader switches on: graphemes and words read an order map, the wipe uses the quad's x.
 */
enum class RevealUnit(val shaderMode: Float) {
    GRAPHEME(1f),
    WORD(2f),
    WIPE(3f),
}

/**
 * A reveal window at clip-relative [timeUs]: units whose order (reading order in `[0, 1)`) lies in
 * `[lo, hi)` are visible, with a linear [softness]-wide fade at both edges (0 = hard step).
 */
data class RevealSample(
    val timeUs: Long,
    val unit: RevealUnit,
    val lo: Double,
    val hi: Double,
    val softness: Double,
) {
    /** Whether every unit (orders `0..1`) is fully visible: no mask needed. */
    val isFullyOpen: Boolean get() = lo <= 0.0 && hi >= 1.0 + softness

    /** Whether no unit is visible: nothing to draw. */
    val isFullyClosed: Boolean get() = hi <= 0.0 || lo >= 1.0 + softness

    companion object {
        /** Reveal samples from the bridge, sanitized and sorted. */
        fun listOf(specs: List<TextRevealSampleSpec>): List<RevealSample> = specs
            .map {
                RevealSample(
                    timeUs = it.timeUs,
                    unit = when (it.unit) {
                        SpecRevealUnit.GRAPHEME -> RevealUnit.GRAPHEME
                        SpecRevealUnit.WORD -> RevealUnit.WORD
                        SpecRevealUnit.WIPE -> RevealUnit.WIPE
                    },
                    lo = finite(it.lo, 0.0).coerceIn(0.0, MAX_EDGE),
                    hi = finite(it.hi, MAX_EDGE).coerceIn(0.0, MAX_EDGE),
                    softness = finite(it.softness, 0.0).coerceIn(0.0, 1.0),
                )
            }
            .sortedBy { it.timeUs }
            .distinctBy { it.timeUs }

        /** Window edges never need to go past this (`1 + max softness`). */
        private const val MAX_EDGE = 2.0

        private fun finite(v: Double, fallback: Double) = if (v.isFinite()) v else fallback
    }
}

/**
 * The reveal window at clip-relative [clipTimeUs], or null when [samples] is empty (fully
 * visible). Between two samples of the same unit [RevealSample.lo] / [RevealSample.hi] are
 * interpolated linearly; when the unit changes the earlier sample is held.
 */
fun revealWindowAt(samples: List<RevealSample>, clipTimeUs: Long): RevealSample? {
    if (samples.isEmpty()) return null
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
    if (a.unit != b.unit || a.softness != b.softness) return a.copy(timeUs = clipTimeUs)
    val t = (clipTimeUs - a.timeUs).toDouble() / (b.timeUs - a.timeUs)
    return a.copy(
        timeUs = clipTimeUs,
        lo = a.lo + (b.lo - a.lo) * t,
        hi = a.hi + (b.hi - a.hi) * t,
    )
}

/**
 * A horizontal run of one line in order-map pixels: order [leftOrder] at [left] going linearly to
 * [rightOrder] at [right]. Equal orders = one unit; different orders = a smooth wipe.
 */
data class OrderSegment(
    val left: Float,
    val right: Float,
    val leftOrder: Double,
    val rightOrder: Double,
) {
    /** The order at [x], clamped into the segment. */
    fun orderAt(x: Float): Double {
        if (leftOrder == rightOrder || right <= left) return leftOrder
        val t = ((x - left) / (right - left)).coerceIn(0f, 1f)
        return leftOrder + (rightOrder - leftOrder) * t
    }
}

/** One laid-out line in order-map pixels: rows `[top, bottom)` and its [segments]. */
data class OrderLine(val top: Float, val bottom: Float, val segments: List<OrderSegment>)

/** Units of one laid-out line, in logical (reading) order, as bounds in order-map pixels. */
data class LineUnits(
    val top: Float,
    val bottom: Float,
    /** Whether the line is read right to left. */
    val rtl: Boolean,
    /**
     * Whether the line holds Arabic script: its units become one smooth wipe in reading direction
     * so joined letters never split (owner decision, Phase 8C).
     */
    val smooth: Boolean,
    /** `(left, right)` of each unit in reading order; zero-width units are dropped. */
    val units: List<Pair<Float, Float>>,
)

/**
 * Turns per-line unit bounds into [OrderLine]s. Discrete unit `i` of `n` (counted over the whole
 * text, in reading order line after line) gets order `(i + 0.5) / n` so In and Out reveals stay
 * symmetric even on short texts; a smooth line spans its units' slice `[start / n, end / n)` as
 * one wipe from its reading-start edge, so lines stay in step.
 */
fun orderLinesOf(lines: List<LineUnits>): List<OrderLine> {
    val total = lines.sumOf { it.units.size }
    if (total == 0) return emptyList()
    val n = total.toDouble()
    var index = 0
    return lines.mapNotNull { line ->
        if (line.units.isEmpty()) return@mapNotNull null
        val start = index
        index += line.units.size
        val segments = if (line.smooth) {
            val left = line.units.minOf { it.first }
            val right = line.units.maxOf { it.second }
            val from = start / n
            val to = index / n
            listOf(
                if (line.rtl) {
                    OrderSegment(left, right, to, from)
                } else {
                    OrderSegment(left, right, from, to)
                },
            )
        } else {
            line.units.mapIndexed { i, (l, r) ->
                val order = (start + i + 0.5) / n
                OrderSegment(l, r, order, order)
            }.sortedBy { it.left }
        }
        OrderLine(line.top, line.bottom, segments)
    }
}

/**
 * Order of the pixel center `(x, y)`: the nearest line by rows, then the segment containing x or
 * else the nearest one, so strokes, shadows, the box and padding go with the closest unit.
 * Null when there are no lines.
 */
fun orderAt(lines: List<OrderLine>, x: Float, y: Float): Double? {
    val line = nearestLine(lines, y) ?: return null
    if (line.segments.isEmpty()) return null
    return orderInSegments(line.segments, x)
}

private fun nearestLine(lines: List<OrderLine>, y: Float): OrderLine? {
    if (lines.isEmpty()) return null
    var best = lines[0]
    var bestDist = distanceTo(y, best.top, best.bottom)
    if (bestDist == 0f) return best
    for (i in 1 until lines.size) {
        val line = lines[i]
        val d = distanceTo(y, line.top, line.bottom)
        if (d < bestDist) {
            best = line
            bestDist = d
            if (d == 0f) break
        }
    }
    return best
}

private fun orderInSegments(segments: List<OrderSegment>, x: Float): Double {
    var best = segments[0]
    var bestDist = Float.MAX_VALUE
    for (s in segments) {
        val d = distanceTo(x, s.left, s.right)
        if (d < bestDist) {
            best = s
            bestDist = d
            if (d == 0f) break
        }
    }
    return best.orderAt(x)
}

private fun distanceTo(v: Float, lo: Float, hi: Float): Float = when {
    v < lo -> lo - v
    v > hi -> v - hi
    else -> 0f
}

/** An order in `[0, 1]` as 16 bits. */
fun packOrder(order: Double): Int = (order.coerceIn(0.0, 1.0) * 65535.0).roundToInt()

/**
 * A [width]×[height] RGBA order map, row 0 at the top: grapheme order in R (high byte) and G,
 * word order in B (high byte) and A. Returned as raw bytes for a non-premultiplied GL upload.
 *
 * Because every row mapping to the same `(graphemeLine, wordLine)` pair is identical, each unique
 * line is swept once and subsequent rows are copied with [System.arraycopy].
 */
fun buildOrderMap(
    width: Int,
    height: Int,
    graphemes: List<OrderLine>,
    words: List<OrderLine>,
): ByteArray {
    val w = max(0, width)
    val h = max(0, height)
    val out = ByteArray(w * h * 4)
    if (w == 0 || h == 0) return out

    val rowBytes = w * 4
    val gRow = IntArray(w)
    val wRow = IntArray(w)
    var hasPrev = false
    var prevG: OrderLine? = null
    var prevW: OrderLine? = null

    for (y in 0 until h) {
        val cy = y + 0.5f
        val gLine = nearestLine(graphemes, cy)
        val wLine = nearestLine(words, cy)
        val rowStart = y * rowBytes
        if (hasPrev && gLine === prevG && wLine === prevW) {
            System.arraycopy(out, rowStart - rowBytes, out, rowStart, rowBytes)
            continue
        }
        if (!hasPrev || gLine !== prevG) fillLineOrders(gLine, w, gRow)
        if (!hasPrev || wLine !== prevW) fillLineOrders(wLine, w, wRow)
        for (x in 0 until w) {
            val g = gRow[x]
            val word = wRow[x]
            val i = rowStart + x * 4
            out[i] = (g ushr 8).toByte()
            out[i + 1] = (g and 0xFF).toByte()
            out[i + 2] = (word ushr 8).toByte()
            out[i + 3] = (word and 0xFF).toByte()
        }
        prevG = gLine
        prevW = wLine
        hasPrev = true
    }
    return out
}

private fun fillLineOrders(line: OrderLine?, width: Int, out: IntArray) {
    val segments = line?.segments
    if (segments.isNullOrEmpty()) {
        out.fill(0)
        return
    }
    if (isSortedNonOverlapping(segments)) {
        var j = 0
        val last = segments.size - 1
        for (x in 0 until width) {
            val cx = x + 0.5f
            while (j < last &&
                distanceTo(cx, segments[j + 1].left, segments[j + 1].right) <
                distanceTo(cx, segments[j].left, segments[j].right)
            ) {
                j++
            }
            out[x] = packOrder(segments[j].orderAt(cx))
        }
        return
    }
    for (x in 0 until width) {
        out[x] = packOrder(orderInSegments(segments, x + 0.5f))
    }
}

private fun isSortedNonOverlapping(segments: List<OrderSegment>): Boolean {
    for (i in 0 until segments.size - 1) {
        if (segments[i].left >= segments[i].right) return false
        if (segments[i].right > segments[i + 1].left) return false
    }
    return segments.last().left < segments.last().right
}

/** Reads back an order packed by [buildOrderMap] (for tests). */
fun unpackOrder(high: Byte, low: Byte): Double =
    (((high.toInt() and 0xFF) shl 8) or (low.toInt() and 0xFF)) / 65535.0

/**
 * Word spans of [text] within `[start, end)`: maximal runs of non-whitespace, as `(from, to)`
 * char indices in logical order.
 */
fun wordSpans(text: CharSequence, start: Int, end: Int): List<Pair<Int, Int>> {
    val spans = ArrayList<Pair<Int, Int>>()
    var i = start
    while (i < end) {
        while (i < end && Character.isWhitespace(text[i])) i++
        if (i >= end) break
        val from = i
        while (i < end && !Character.isWhitespace(text[i])) i++
        spans.add(from to i)
    }
    return spans
}
