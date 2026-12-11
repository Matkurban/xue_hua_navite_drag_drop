package com.kurban.xue_hua_navite_drag_drop.dragout

import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Standalone [MethodChannel.Result] callback for awaiting async file writes
 * during Android drag-out preparation.
 */
class AsyncFileWriteCallback(
    private val targetFile: File,
    private val onItemCompleted: (File?) -> Unit
) : MethodChannel.Result {

    override fun success(result: Any?) {
        if (result == true && targetFile.exists()) {
            onItemCompleted(targetFile)
        } else {
            onItemCompleted(null)
        }
    }

    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
        onItemCompleted(null)
    }

    override fun notImplemented() {
        onItemCompleted(null)
    }
}
