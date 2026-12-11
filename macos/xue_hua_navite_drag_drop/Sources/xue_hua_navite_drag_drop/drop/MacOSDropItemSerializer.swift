import Foundation
import UniformTypeIdentifiers

/// Serializes dropped macOS file and folder URLs recursively and creates security-scoped bookmarks.
enum MacOSDropItemSerializer {
  static func serializeURL(_ url: URL, depth: Int) -> [String: Any?] {
    let resourceKeys: Set<URLResourceKey> = [
      .nameKey,
      .isDirectoryKey,
      .fileSizeKey,
      .contentTypeKey
    ]
    let values = try? url.resourceValues(forKeys: resourceKeys)
    let isDirectory = values?.isDirectory ?? false
    let name = values?.name ?? url.lastPathComponent
    var size = values?.fileSize ?? 0
    let mimeType = values?.contentType?.preferredMIMEType

    var bookmarkBase64: String? = nil
    if depth == 0 {
      if let bookmarkData = try? url.bookmarkData(
        options: .withSecurityScope,
        includingResourceValuesForKeys: nil,
        relativeTo: nil
      ) {
        bookmarkBase64 = bookmarkData.base64EncodedString()
      }
    }

    var children: [[String: Any?]] = []
    if isDirectory && depth < 3 {
      if let subUrls = try? FileManager.default.contentsOfDirectory(
        at: url,
        includingPropertiesForKeys: Array(resourceKeys),
        options: [.skipsHiddenFiles]
      ) {
        children = subUrls.map { serializeURL($0, depth: depth + 1) }
        size = children.reduce(0) { sum, dict in
          sum + ((dict["size"] as? Int) ?? 0)
        }
      }
    }

    return [
      "name": name,
      "path": url.path,
      "uri": url.absoluteString,
      "isDirectory": isDirectory,
      "size": size,
      "mimeType": mimeType,
      "bookmark": bookmarkBase64,
      "children": children
    ]
  }
}
