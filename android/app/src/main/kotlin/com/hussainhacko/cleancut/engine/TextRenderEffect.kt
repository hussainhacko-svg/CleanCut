package com.hussainhacko.cleancut.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.opengl.GLES20
import android.opengl.GLUtils
import android.text.Layout
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.VideoFrameProcessingException
import androidx.media3.common.util.GlProgram
import androidx.media3.common.util.GlUtil
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BaseGlShaderProgram
import androidx.media3.effect.GlEffect
import androidx.media3.effect.GlShaderProgram
import io.flutter.FlutterInjector
import java.util.LinkedHashMap
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Composition-wide OpenGL ES effect that composites [liveTexts] on top of the video frame.
 *
 * Text bitmaps are rasterized once per `(text, style, canvasSize)` via Android's [StaticLayout]
 * (full Arabic/RTL BiDi shaping) and cached as GL textures; transform changes (position, scale,
 * rotation, opacity, keyframes) only update the quad uniforms on the GPU.
 */
@OptIn(UnstableApi::class)
class TextRenderEffect(
    private val liveTexts: LiveTextLayers,
    private val canvasWidth: Int,
    private val canvasHeight: Int,
) : GlEffect {
    override fun toGlShaderProgram(context: Context, useHdr: Boolean): GlShaderProgram =
        TextRenderProgram(context, useHdr, liveTexts, canvasWidth, canvasHeight)
}

private data class TextTextureKey(
    val text: String,
    val style: PlannedTextStyle,
    val canvasWidth: Int,
    val canvasHeight: Int,
)

private data class TextTextureEntry(
    val texId: Int,
    val logicalWidthPx: Double,
    val logicalHeightPx: Double,
)

private data class FontCacheKey(
    val fontAsset: String,
    val boldFontAsset: String?,
    val isVariable: Boolean,
    val bold: Boolean,
    val italic: Boolean,
)

/** Loads bundled Flutter TTF fonts into Android [Typeface]s, cached per process. */
internal object TextFontLibrary {
    private const val TAG = "CleanCutTextFonts"
    private val cache = HashMap<FontCacheKey, Typeface>()

    @Synchronized
    fun get(context: Context, style: PlannedTextStyle): Typeface {
        val key = FontCacheKey(
            fontAsset = style.fontAsset,
            boldFontAsset = style.boldFontAsset,
            isVariable = style.isVariableFont,
            bold = style.bold,
            italic = style.italic,
        )
        cache[key]?.let { return it }
        val loaded = loadTypeface(context, key)
        cache[key] = loaded
        return loaded
    }

    private fun resolveAssetPath(assetPath: String): String =
        runCatching {
            FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(assetPath)
        }.getOrDefault("flutter_assets/$assetPath")

    private fun loadTypeface(context: Context, key: FontCacheKey): Typeface {
        val boldAsset = key.boldFontAsset?.takeIf { it.isNotEmpty() }
        val useDedicatedBold = key.bold && boldAsset != null
        val chosenAsset = if (useDedicatedBold) boldAsset else key.fontAsset
        val resolved = resolveAssetPath(chosenAsset)
        val base = runCatching {
            if (!useDedicatedBold && key.isVariable) {
                val weight = if (key.bold) 700 else 400
                Typeface.Builder(context.assets, resolved)
                    .setFontVariationSettings("'wght' $weight")
                    .build()
            } else {
                Typeface.createFromAsset(context.assets, resolved)
            }
        }.onFailure {
            Log.w(TAG, "Failed to load font $resolved", it)
        }.getOrNull() ?: Typeface.DEFAULT

        val needsSyntheticBold = key.bold && !useDedicatedBold && !key.isVariable
        val desiredStyle = when {
            needsSyntheticBold && key.italic -> Typeface.BOLD_ITALIC
            needsSyntheticBold -> Typeface.BOLD
            key.italic -> Typeface.ITALIC
            else -> Typeface.NORMAL
        }
        return if (desiredStyle == Typeface.NORMAL) base else Typeface.create(base, desiredStyle)
    }
}

/** Rasterizes a [TextClip]'s text into a tight premultiplied ARGB_8888 [Bitmap]. */
internal object TextBitmapRasterizer {
    /** Oversampling factor so scaled-up text stays crisp. */
    private const val RENDER_SCALE = 1.5f
    private const val MAX_BITMAP_SIDE = 2048

    data class RasterizedText(
        val bitmap: Bitmap,
        val logicalWidthPx: Double,
        val logicalHeightPx: Double,
    )

    /** Draws [layout] with box, shadows, strokes (outermost first) and fill, in that order. */
    private fun drawStyled(
        canvas: Canvas,
        layout: StaticLayout,
        paint: TextPaint,
        style: PlannedTextStyle,
        emPx: Float,
    ) {
        val w = layout.width.toFloat()
        val h = layout.height.toFloat()

        style.box?.let { box ->
            if ((box.colorArgb ushr 24) != 0) {
                val boxPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = box.colorArgb }
                val p = ((style.totalStrokeEm + box.padding) * emPx).toFloat()
                val rect = RectF(-p, -p, w + p, h + p)
                val radius = min((box.cornerRadius * emPx).toFloat(), min(rect.width(), rect.height()) * 0.5f)
                canvas.drawRoundRect(rect, radius, radius, boxPaint)
            }
        }

        val silhouetteWidth = (style.totalStrokeEm * emPx * 2.0).toFloat()
        paint.strokeJoin = Paint.Join.ROUND
        paint.strokeCap = Paint.Cap.ROUND
        for (shadow in style.shadows) {
            if ((shadow.colorArgb ushr 24) == 0) continue
            val (dx, dy) = shadow.offsetEm()
            paint.shader = null
            paint.color = shadow.colorArgb
            paint.style = if (silhouetteWidth > 0f) Paint.Style.FILL_AND_STROKE else Paint.Style.FILL
            paint.strokeWidth = silhouetteWidth
            paint.maskFilter = if (shadow.blur > 0.0) {
                BlurMaskFilter((shadow.blur * emPx).toFloat().coerceAtLeast(0.5f), BlurMaskFilter.Blur.NORMAL)
            } else {
                null
            }
            canvas.save()
            canvas.translate((dx * emPx).toFloat(), (dy * emPx).toFloat())
            layout.draw(canvas)
            canvas.restore()
        }
        paint.maskFilter = null

        // Strokes stack outward: draw the widest ring first so inner rings sit on top.
        for (i in style.strokes.indices.reversed()) {
            paint.shader = null
            paint.color = style.strokes[i].colorArgb
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = (style.strokeExtentEm(i) * emPx * 2.0).toFloat()
            layout.draw(canvas)
        }

        paint.style = Paint.Style.FILL
        paint.strokeWidth = 0f
        val gradient = style.gradient
        if (gradient != null) {
            val pts = gradient.endPoints(w.toDouble(), h.toDouble())
            paint.color = 0xFF000000.toInt()
            paint.shader = LinearGradient(
                pts[0].toFloat(),
                pts[1].toFloat(),
                pts[2].toFloat(),
                pts[3].toFloat(),
                gradient.startArgb,
                gradient.endArgb,
                Shader.TileMode.CLAMP,
            )
        } else {
            paint.shader = null
            paint.color = style.colorArgb
        }
        layout.draw(canvas)
        paint.shader = null
    }

    fun rasterize(
        context: Context,
        text: String,
        style: PlannedTextStyle,
        canvasWidth: Int,
        canvasHeight: Int,
    ): RasterizedText? {
        if (text.isBlank()) return null
        val fontSizePx = style.fontSizePx(canvasWidth, canvasHeight)
        val scale = RENDER_SCALE
        val paint = TextPaint(
            Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG,
        ).apply {
            typeface = TextFontLibrary.get(context, style)
            textSize = fontSizePx * scale
            color = style.colorArgb
            isUnderlineText = style.underline
            // Preserve cursive Arabic letter joining by skipping extra tracking when Arabic is present.
            if (!PlannedTextStyle.containsArabic(text) && style.letterSpacing != 0.0) {
                letterSpacing = style.letterSpacing.toFloat()
            }
        }

        val maxWrapPx = (canvasWidth * 0.92f * scale).roundToInt().coerceIn(16, MAX_BITMAP_SIDE - 32)
        val isRtl = TextDirectionHeuristics.FIRSTSTRONG_LTR.isRtl(text, 0, text.length)
        val layoutAlign = when (style.alignment) {
            TextAlignmentMode.CENTER -> Layout.Alignment.ALIGN_CENTER
            TextAlignmentMode.LEFT -> if (isRtl) Layout.Alignment.ALIGN_OPPOSITE else Layout.Alignment.ALIGN_NORMAL
            TextAlignmentMode.RIGHT -> if (isRtl) Layout.Alignment.ALIGN_NORMAL else Layout.Alignment.ALIGN_OPPOSITE
        }

        val lineMult = style.lineHeight.toFloat().coerceIn(0.8f, 2.5f)
        val measureLayout = StaticLayout.Builder.obtain(text, 0, text.length, paint, maxWrapPx)
            .setAlignment(layoutAlign)
            .setTextDirection(TextDirectionHeuristics.FIRSTSTRONG_LTR)
            .setLineSpacing(0f, lineMult)
            .setIncludePad(true)
            .build()

        var maxLineW = 1f
        for (line in 0 until measureLayout.lineCount) {
            maxLineW = max(maxLineW, measureLayout.getLineWidth(line))
        }
        val tightWidth = ceil(maxLineW).toInt().coerceIn(1, maxWrapPx)
        val finalLayout = if (tightWidth < maxWrapPx) {
            StaticLayout.Builder.obtain(text, 0, text.length, paint, tightWidth)
                .setAlignment(layoutAlign)
                .setTextDirection(TextDirectionHeuristics.FIRSTSTRONG_LTR)
                .setLineSpacing(0f, lineMult)
                .setIncludePad(true)
                .build()
        } else {
            measureLayout
        }

        // Pad generously for italic overhangs, Arabic diacritics/ascenders, and underline strokes,
        // plus a symmetric margin for the box, strokes and shadows (keeps the quad centered).
        val emPx = fontSizePx * scale
        val basePad = ceil(emPx * 0.25f).toInt().coerceAtLeast(8)
        val pad = basePad + ceil(style.effectMarginEm() * emPx).toInt()
        val rawW = finalLayout.width + pad * 2
        val rawH = finalLayout.height + pad * 2
        val clampScale = min(1f, MAX_BITMAP_SIDE.toFloat() / max(rawW, rawH).coerceAtLeast(1))
        val bmpW = (rawW * clampScale).roundToInt().coerceAtLeast(2)
        val bmpH = (rawH * clampScale).roundToInt().coerceAtLeast(2)

        val bitmap = Bitmap.createBitmap(bmpW, bmpH, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        if (clampScale < 1f) canvas.scale(clampScale, clampScale)
        canvas.translate(pad.toFloat(), pad.toFloat())
        drawStyled(canvas, finalLayout, paint, style, emPx)

        val effectiveScale = scale * clampScale
        return RasterizedText(
            bitmap = bitmap,
            logicalWidthPx = bmpW.toDouble() / effectiveScale,
            logicalHeightPx = bmpH.toDouble() / effectiveScale,
        )
    }
}

@OptIn(UnstableApi::class)
private class TextRenderProgram(
    private val context: Context,
    useHdr: Boolean,
    private val liveTexts: LiveTextLayers,
    private val canvasWidth: Int,
    private val canvasHeight: Int,
) : BaseGlShaderProgram(useHdr, /* texturePoolCapacity= */ 1) {
    private val copyProgram = GlProgram(VERTEX_PASSTHROUGH, FRAGMENT_PASSTHROUGH).apply {
        setBufferAttribute("aPosition", FULLSCREEN_QUAD, 2)
        setBufferAttribute("aTexCoord", FULLSCREEN_UV, 2)
    }
    private val overlayProgram = GlProgram(VERTEX_OVERLAY, FRAGMENT_OVERLAY).apply {
        setBufferAttribute("aTexCoord", OVERLAY_UV, 2)
    }

    private val textureCache = LinkedHashMap<TextTextureKey, TextTextureEntry>()

    override fun configure(inputWidth: Int, inputHeight: Int): Size = Size(canvasWidth, canvasHeight)

    override fun drawFrame(inputTexId: Int, presentationTimeUs: Long) {
        try {
            // 1. Copy the underlying composited video frame straight through.
            GLES20.glDisable(GLES20.GL_BLEND)
            copyProgram.use()
            copyProgram.setSamplerTexIdUniform("uTex", inputTexId, 0)
            copyProgram.bindAttributesAndUniforms()
            GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)

            val tracks = liveTexts.tracks
            if (tracks.isEmpty()) return

            // Prune textures that no longer belong to any clip in the current composition.
            pruneUnusedTextures(tracks)

            val totalDurationUs = liveTexts.totalDurationUs
            var blendEnabled = false

            // 2. Draw active text tracks back-to-front (index 0 is frontmost).
            for (t in tracks.indices.reversed()) {
                val clip = tracks[t].activeClipAt(presentationTimeUs, totalDurationUs) ?: continue
                val clipTimeUs = (presentationTimeUs - clip.startUs).coerceIn(0L, clip.durationUs)
                val sample = clip.transformAt(clipTimeUs)
                if (sample.opacity <= 0.001) continue

                val entry = textureFor(clip) ?: continue
                if (!blendEnabled) {
                    GLES20.glEnable(GLES20.GL_BLEND)
                    // Android Canvas Bitmaps are premultiplied RGBA.
                    GLES20.glBlendFunc(GLES20.GL_ONE, GLES20.GL_ONE_MINUS_SRC_ALPHA)
                    overlayProgram.use()
                    blendEnabled = true
                }

                val verts = textQuadNdcVertices(
                    boxWidthPx = entry.logicalWidthPx,
                    boxHeightPx = entry.logicalHeightPx,
                    canvasWidth = canvasWidth,
                    canvasHeight = canvasHeight,
                    sample = sample,
                )
                overlayProgram.setBufferAttribute("aPosition", verts, 2)
                overlayProgram.setSamplerTexIdUniform("uTex", entry.texId, 0)
                overlayProgram.setFloatUniform("uOpacity", sample.opacity.toFloat().coerceIn(0f, 1f))
                overlayProgram.bindAttributesAndUniforms()
                GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
            }

            if (blendEnabled) {
                GLES20.glDisable(GLES20.GL_BLEND)
            }
            GlUtil.checkGlError()
        } catch (e: GlUtil.GlException) {
            throw VideoFrameProcessingException(e, presentationTimeUs)
        }
    }

    private fun textureFor(clip: PlannedTextClip): TextTextureEntry? {
        val key = TextTextureKey(clip.text, clip.style, canvasWidth, canvasHeight)
        textureCache[key]?.let { return it }
        val rasterized = TextBitmapRasterizer.rasterize(
            context,
            clip.text,
            clip.style,
            canvasWidth,
            canvasHeight,
        ) ?: return null
        val texId = uploadBitmapTexture(rasterized.bitmap)
        rasterized.bitmap.recycle()
        val entry = TextTextureEntry(
            texId = texId,
            logicalWidthPx = rasterized.logicalWidthPx,
            logicalHeightPx = rasterized.logicalHeightPx,
        )
        textureCache[key] = entry
        return entry
    }

    private fun pruneUnusedTextures(tracks: List<PlannedTextTrack>) {
        if (textureCache.isEmpty()) return
        val activeKeys = HashSet<TextTextureKey>()
        for (track in tracks) {
            for (clip in track.items) {
                if (clip.text.isNotBlank()) {
                    activeKeys.add(TextTextureKey(clip.text, clip.style, canvasWidth, canvasHeight))
                }
            }
        }
        val iter = textureCache.entries.iterator()
        while (iter.hasNext()) {
            val (key, entry) = iter.next()
            if (key !in activeKeys) {
                GlUtil.deleteTexture(entry.texId)
                iter.remove()
            }
        }
    }

    private fun uploadBitmapTexture(bitmap: Bitmap): Int {
        val ids = IntArray(1)
        GLES20.glGenTextures(1, ids, 0)
        val id = ids[0]
        GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, id)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
        GLUtils.texImage2D(GLES20.GL_TEXTURE_2D, 0, bitmap, 0)
        GlUtil.checkGlError()
        return id
    }

    override fun release() {
        for (entry in textureCache.values) {
            runCatching { GlUtil.deleteTexture(entry.texId) }
        }
        textureCache.clear()
        runCatching { copyProgram.delete() }
        runCatching { overlayProgram.delete() }
        super.release()
    }

    companion object {
        private val FULLSCREEN_QUAD = floatArrayOf(
            -1f, -1f,
            1f, -1f,
            -1f, 1f,
            1f, 1f,
        )
        private val FULLSCREEN_UV = floatArrayOf(
            0f, 0f,
            1f, 0f,
            0f, 1f,
            1f, 1f,
        )
        // Matches textQuadNdcVertices order: TL, BL, TR, BR (bitmap row 0 is v=0).
        private val OVERLAY_UV = floatArrayOf(
            0f, 0f,
            0f, 1f,
            1f, 0f,
            1f, 1f,
        )

        private const val VERTEX_PASSTHROUGH = """
            attribute vec2 aPosition;
            attribute vec2 aTexCoord;
            varying vec2 vTexCoord;
            void main() {
                gl_Position = vec4(aPosition, 0.0, 1.0);
                vTexCoord = aTexCoord;
            }
        """

        private const val FRAGMENT_PASSTHROUGH = """
            precision mediump float;
            uniform sampler2D uTex;
            varying vec2 vTexCoord;
            void main() {
                gl_FragColor = texture2D(uTex, vTexCoord);
            }
        """

        private const val VERTEX_OVERLAY = """
            attribute vec2 aPosition;
            attribute vec2 aTexCoord;
            varying vec2 vTexCoord;
            void main() {
                gl_Position = vec4(aPosition, 0.0, 1.0);
                vTexCoord = aTexCoord;
            }
        """

        private const val FRAGMENT_OVERLAY = """
            precision mediump float;
            uniform sampler2D uTex;
            uniform float uOpacity;
            varying vec2 vTexCoord;
            void main() {
                gl_FragColor = texture2D(uTex, vTexCoord) * uOpacity;
            }
        """
    }
}
