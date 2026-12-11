package com.kurban.xue_hua_navite_drag_drop.dragout

import android.app.Activity
import android.content.ClipData
import android.content.ClipDescription
import android.graphics.BitmapFactory
import android.os.SystemClock
import android.util.Log
import android.view.MotionEvent
import android.view.View
import android.widget.ImageView
import androidx.core.content.FileProvider
import com.kurban.xue_hua_navite_drag_drop.drop.DropItemSerializer
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID

private const val TAG = "XueHuaDragDrop"

/**
 * Coordinates Android outbound drag-and-drop sessions (Mode A local files and
 * Mode B async-written files) and tracks whether a local drag-out is active.
 */
class DragOutCoordinator(private val channel: MethodChannel) {

    @Volatile
    private var isDragOutActive: Boolean = false

    fun consumeActiveDragOut(): Boolean {
        val wasActive = isDragOutActive
        isDragOutActive = false
        return wasActive
    }

    fun startDragOut(
        activity: Activity?,
        items: List<Map<String, Any?>>,
        touchX: Double,
        touchY: Double,
        result: MethodChannel.Result
    ) {
        val rootView = activity?.window?.decorView
        if (activity == null || rootView == null) {
            result.success(false)
            return
        }

        val resolvedFiles = mutableListOf<File>()
        val pendingAsync = mutableListOf<Map<String, Any?>>()

        for (item in items) {
            val isAsync = (item["isAsync"] as? Boolean) ?: false
            val filePath = item["filePath"] as? String
            if (!isAsync && !filePath.isNullOrEmpty()) {
                val file = File(filePath)
                if (file.exists()) {
                    resolvedFiles.add(file)
                } else {
                    Log.w(TAG, "Skipping missing Mode A path: $filePath")
                }
            } else if (isAsync) {
                pendingAsync.add(item)
            }
        }

        val previewBytes = items.firstOrNull()?.get("previewImage") as? ByteArray

        if (pendingAsync.isEmpty()) {
            val started = startAndroidDragWithFiles(
                activity, rootView, resolvedFiles, previewBytes, touchX, touchY
            )
            result.success(started)
            return
        }

        val sessionExportDir = File(
            activity.cacheDir,
            "xue_hua_drag_out/${UUID.randomUUID()}"
        ).apply { mkdirs() }
        var remaining = pendingAsync.size
        var replied = false

        fun finishAsync() {
            if (replied) return
            replied = true
            val started = startAndroidDragWithFiles(
                activity, rootView, resolvedFiles, previewBytes, touchX, touchY
            )
            result.success(started)
        }

        for ((index, asyncItem) in pendingAsync.withIndex()) {
            val id = asyncItem["id"] as? String ?: ""
            val rawName = asyncItem["fileName"] as? String
            val safeName = DropItemSerializer.sanitizeFileName(rawName, "exported_file")
            val itemDir = File(sessionExportDir, "item_$index").apply { mkdirs() }
            val targetFile = File(itemDir, safeName)

            val callback = AsyncFileWriteCallback(targetFile) { writtenFile ->
                if (writtenFile != null) {
                    resolvedFiles.add(writtenFile)
                }
                remaining--
                if (remaining == 0) {
                    finishAsync()
                }
            }

            channel.invokeMethod(
                "onRequestAsyncFileWrite",
                mapOf(
                    "id" to id,
                    "destinationPath" to targetFile.absolutePath
                ),
                callback
            )
        }
    }

    private fun seedPointerForDrag(rootView: View, logicalX: Double, logicalY: Double) {
        val density = rootView.resources.displayMetrics.density.coerceAtLeast(1.0f)
        val width = rootView.width.takeIf { it > 0 } ?: rootView.resources.displayMetrics.widthPixels
        val height = rootView.height.takeIf { it > 0 } ?: rootView.resources.displayMetrics.heightPixels
        val x = if (logicalX > 0) (logicalX * density).toFloat() else width / 2f
        val y = if (logicalY > 0) (logicalY * density).toFloat() else height / 2f
        val now = SystemClock.uptimeMillis()
        val down = MotionEvent.obtain(now, now, MotionEvent.ACTION_DOWN, x, y, 0)
        try {
            rootView.dispatchTouchEvent(down)
        } finally {
            down.recycle()
        }
    }

    private fun startAndroidDragWithFiles(
        activity: Activity,
        rootView: View,
        files: List<File>,
        previewBytes: ByteArray?,
        touchX: Double,
        touchY: Double
    ): Boolean {
        if (files.isEmpty()) {
            channel.invokeMethod("onDragOutEnded", mapOf("success" to false))
            return false
        }
        val authority = "${activity.packageName}.xue_hua_drag_drop.provider"
        var clipData: ClipData? = null

        for (file in files) {
            if (!file.exists()) continue
            try {
                val uri = FileProvider.getUriForFile(activity, authority, file)
                if (clipData == null) {
                    clipData = ClipData(
                        file.name,
                        arrayOf(ClipDescription.MIMETYPE_TEXT_URILIST),
                        ClipData.Item(uri)
                    )
                } else {
                    clipData.addItem(ClipData.Item(uri))
                }
            } catch (e: Exception) {
                Log.e(TAG, "FileProvider failed for ${file.absolutePath}", e)
            }
        }

        if (clipData == null) {
            channel.invokeMethod("onDragOutEnded", mapOf("success" to false))
            return false
        }

        seedPointerForDrag(rootView, touchX, touchY)

        val shadowBuilder = createShadowBuilder(activity, rootView, previewBytes)
        val flags = View.DRAG_FLAG_GLOBAL or View.DRAG_FLAG_GLOBAL_URI_READ

        val osStarted = try {
            rootView.startDragAndDrop(clipData, shadowBuilder, null, flags)
        } catch (e: Exception) {
            Log.e(TAG, "startDragAndDrop threw", e)
            false
        }

        if (!osStarted) {
            isDragOutActive = false
            rootView.post {
                channel.invokeMethod("onDragOutEnded", mapOf("success" to false))
            }
            return true
        }
        isDragOutActive = true
        return true
    }

    private fun createShadowBuilder(
        activity: Activity,
        fallbackView: View,
        previewBytes: ByteArray?
    ): View.DragShadowBuilder {
        if (previewBytes != null && previewBytes.isNotEmpty()) {
            val bitmap = BitmapFactory.decodeByteArray(previewBytes, 0, previewBytes.size)
            if (bitmap != null) {
                return BitmapDragShadowBuilder(bitmap)
            }
        }
        val iconView = ImageView(activity)
        return View.DragShadowBuilder(iconView.takeIf { it.width > 0 } ?: fallbackView)
    }
}
