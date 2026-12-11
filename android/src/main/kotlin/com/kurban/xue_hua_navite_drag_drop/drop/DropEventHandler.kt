package com.kurban.xue_hua_navite_drag_drop.drop

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.view.DragEvent
import android.view.View
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Manages the `decorView` `OnDragListener` lifecycle and dispatches drop events
 * asynchronously off the main thread.
 */
class DropEventHandler(
    private val channel: MethodChannel,
    private val consumeActiveDragOut: () -> Boolean
) {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private var attachedView: View? = null
    private var allowDrop: Boolean = true
    @Volatile
    private var disposed: Boolean = false

    fun setAllowDrop(allow: Boolean) {
        allowDrop = allow
    }

    fun attach(activity: Activity) {
        val rootView = activity.window?.decorView ?: return
        if (attachedView === rootView) {
            return
        }
        detach()

        val density = activity.resources.displayMetrics.density.coerceAtLeast(1.0f)
        rootView.setOnDragListener { _, event ->
            handleDragEvent(activity, density, event)
        }
        attachedView = rootView
    }

    fun detach() {
        attachedView?.setOnDragListener(null)
        attachedView = null
    }

    fun dispose() {
        disposed = true
        detach()
        ioExecutor.shutdownNow()
    }

    private fun handleDragEvent(
        activity: Activity,
        density: Float,
        event: DragEvent
    ): Boolean {
        val logicalX = (event.x / density).toDouble()
        val logicalY = (event.y / density).toDouble()
        return when (event.action) {
            DragEvent.ACTION_DRAG_STARTED -> true
            DragEvent.ACTION_DRAG_ENTERED -> {
                channel.invokeMethod("onDragEntered", mapOf("x" to logicalX, "y" to logicalY))
                true
            }
            DragEvent.ACTION_DRAG_LOCATION -> {
                channel.invokeMethod("onDragUpdated", mapOf("x" to logicalX, "y" to logicalY))
                true
            }
            DragEvent.ACTION_DRAG_EXITED -> {
                channel.invokeMethod("onDragExited", null)
                true
            }
            DragEvent.ACTION_DROP -> {
                if (!allowDrop) {
                    false
                } else {
                    val dropPermissions = activity.requestDragAndDropPermissions(event)
                    val clipData = event.clipData
                    ioExecutor.execute {
                        try {
                            val items = DropItemSerializer.extractClipDataItems(activity, clipData)
                            if (!disposed) {
                                mainHandler.post {
                                    if (!disposed) {
                                        channel.invokeMethod(
                                            "onPerformDrop",
                                            mapOf(
                                                "x" to logicalX,
                                                "y" to logicalY,
                                                "items" to items
                                            )
                                        )
                                    }
                                }
                            }
                        } finally {
                            dropPermissions?.release()
                        }
                    }
                    true
                }
            }
            DragEvent.ACTION_DRAG_ENDED -> {
                if (consumeActiveDragOut()) {
                    channel.invokeMethod(
                        "onDragOutEnded",
                        mapOf("success" to event.result)
                    )
                }
                channel.invokeMethod("onDragExited", null)
                true
            }
            else -> false
        }
    }
}
