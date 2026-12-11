package com.kurban.xue_hua_navite_drag_drop.drop

import android.app.Activity
import android.content.ClipData
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import java.io.File
import java.io.FileOutputStream
import java.util.UUID

/**
 * Serializes local files and `content://` URIs into platform channel payloads,
 * with path-traversal sanitization and per-item collision isolation.
 */
object DropItemSerializer {

    private val ILLEGAL_NAME_CHARS = Regex("[/\\\\:*?\"<>|\\x00-\\x1F]")

    fun sanitizeFileName(rawName: String?, fallback: String = "dropped_file"): String {
        val base = rawName
            ?.replace('\\', '/')
            ?.substringAfterLast('/')
            ?.replace(ILLEGAL_NAME_CHARS, "_")
            ?.trim()
            ?.trimEnd('.')
            ?: ""
        if (base.isEmpty() || base == "." || base == "..") {
            return fallback
        }
        return base
    }

    fun extractClipDataItems(act: Activity, clipData: ClipData?): List<Map<String, Any?>> {
        if (clipData == null) return emptyList()
        val results = mutableListOf<Map<String, Any?>>()
        val dropCacheDir = File(act.cacheDir, "xue_hua_drop_${UUID.randomUUID()}").apply {
            mkdirs()
        }

        for (i in 0 until clipData.itemCount) {
            val uri = clipData.getItemAt(i).uri ?: continue
            if (uri.scheme == "file") {
                val path = uri.path ?: continue
                results.add(serializeLocalFile(File(path), 0))
            } else if (uri.scheme == "content") {
                val itemDir = File(dropCacheDir, "item_$i").apply { mkdirs() }
                val itemMap = copyContentUriToCache(act, uri, itemDir)
                if (itemMap != null) {
                    results.add(itemMap)
                }
            }
        }
        return results
    }

    fun serializeLocalFile(file: File, depth: Int): Map<String, Any?> {
        val isDir = file.isDirectory
        var totalSize = if (isDir) 0L else file.length()
        val children = mutableListOf<Map<String, Any?>>()

        if (isDir && depth < 3) {
            file.listFiles()?.forEach { child ->
                if (!child.name.startsWith(".")) {
                    val serializedChild = serializeLocalFile(child, depth + 1)
                    totalSize += (serializedChild["size"] as? Long) ?: 0L
                    children.add(serializedChild)
                }
            }
        }

        return mapOf(
            "name" to file.name,
            "path" to file.absolutePath,
            "uri" to Uri.fromFile(file).toString(),
            "isDirectory" to isDir,
            "size" to totalSize,
            "children" to children
        )
    }

    private fun copyContentUriToCache(
        act: Activity,
        uri: Uri,
        destDir: File
    ): Map<String, Any?>? {
        val resolver = act.contentResolver
        val mimeType = resolver.getType(uri)
        val isTree = DocumentsContract.isTreeUri(uri) ||
            mimeType == DocumentsContract.Document.MIME_TYPE_DIR

        var rawDisplayName = uri.lastPathSegment?.substringAfterLast('/')
        resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) {
                    rawDisplayName = cursor.getString(idx) ?: rawDisplayName
                }
            }
        }
        val safeName = sanitizeFileName(rawDisplayName, "dropped_file")

        if (isTree) {
            val folder = File(destDir, safeName).apply { mkdirs() }
            return mapOf(
                "name" to safeName,
                "path" to folder.absolutePath,
                "uri" to uri.toString(),
                "isDirectory" to true,
                "size" to 0L,
                "mimeType" to mimeType,
                "children" to emptyList<Map<String, Any?>>()
            )
        }

        val targetFile = File(destDir, safeName)
        return try {
            resolver.openInputStream(uri)?.use { input ->
                FileOutputStream(targetFile).use { output ->
                    input.copyTo(output)
                }
            }
            mapOf(
                "name" to safeName,
                "path" to targetFile.absolutePath,
                "uri" to uri.toString(),
                "isDirectory" to false,
                "size" to targetFile.length(),
                "mimeType" to mimeType,
                "children" to emptyList<Map<String, Any?>>()
            )
        } catch (_: Exception) {
            null
        }
    }
}
