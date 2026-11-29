package com.crate.snap

import android.content.Context
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.view.View
import kotlin.math.cos
import kotlin.math.sin

class AmbientWallpaperView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var phase = 0f
    private val tick = object : Runnable {
        override fun run() {
            phase += 0.006f
            invalidate()
            postDelayed(this, 33L)
        }
    }

    init {
        setBackgroundColor(Color.rgb(8, 10, 18))
        post(tick)
    }

    override fun onDetachedFromWindow() {
        removeCallbacks(tick)
        super.onDetachedFromWindow()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat()
        val h = height.toFloat()
        if (w <= 0f || h <= 0f) return

        paint.shader = LinearGradient(
            0f, 0f, w, h,
            Color.rgb(8, 10, 20),
            Color.rgb(22, 18, 34),
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, w, h, paint)

        drawOrb(canvas, w * (0.20f + 0.06f * cos(phase).toFloat()), h * 0.25f, h * 0.48f, Color.rgb(70, 52, 130))
        drawOrb(canvas, w * (0.78f + 0.05f * sin(phase * 0.8f).toFloat()), h * 0.32f, h * 0.42f, Color.rgb(24, 92, 120))
        drawOrb(canvas, w * (0.58f + 0.07f * cos(phase * 0.65f).toFloat()), h * 0.86f, h * 0.55f, Color.rgb(90, 35, 92))
    }

    private fun drawOrb(canvas: Canvas, cx: Float, cy: Float, radius: Float, color: Int) {
        paint.shader = RadialGradient(
            cx, cy, radius,
            Color.argb(170, Color.red(color), Color.green(color), Color.blue(color)),
            Color.TRANSPARENT,
            Shader.TileMode.CLAMP
        )
        canvas.drawCircle(cx, cy, radius, paint)
    }
}
