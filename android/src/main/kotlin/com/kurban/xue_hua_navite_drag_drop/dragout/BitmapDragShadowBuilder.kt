package com.kurban.xue_hua_navite_drag_drop.dragout

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Point
import android.graphics.Rect
import android.view.View

/**
 * Custom [View.DragShadowBuilder] that proportionally scales preview bitmaps
 * so their longest edge never exceeds 320px instead of cropping.
 */
class BitmapDragShadowBuilder(private val bitmap: Bitmap) : View.DragShadowBuilder() {

    private val scaledWidth: Int
    private val scaledHeight: Int

    init {
        val srcWidth = bitmap.width.coerceAtLeast(1)
        val srcHeight = bitmap.height.coerceAtLeast(1)
        val maxSide = 320f
        val scale = if (srcWidth > maxSide || srcHeight > maxSide) {
            minOf(maxSide / srcWidth, maxSide / srcHeight)
        } else {
            1f
        }
        scaledWidth = (srcWidth * scale).toInt().coerceAtLeast(1)
        scaledHeight = (srcHeight * scale).toInt().coerceAtLeast(1)
    }

    override fun onProvideShadowMetrics(outShadowSize: Point, outShadowTouchPoint: Point) {
        outShadowSize.set(scaledWidth, scaledHeight)
        outShadowTouchPoint.set(scaledWidth / 2, scaledHeight / 2)
    }

    override fun onDrawShadow(canvas: Canvas) {
        val destRect = Rect(0, 0, scaledWidth, scaledHeight)
        canvas.drawBitmap(bitmap, null, destRect, null)
    }
}
