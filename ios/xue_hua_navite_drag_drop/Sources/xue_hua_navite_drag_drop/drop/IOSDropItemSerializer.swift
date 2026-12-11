import Foundation
import UniformTypeIdentifiers

/// Serializes dropped local URLs recursively and resolves preferred UTIs and safe filenames on iOS.
enum IOSDropItemSerializer {
  static func sanitizeFileName(_ rawName: String, fallback: String) -> String {
    let normalized = rawName.replacingOccurrences(of: "\\", with: "/")
    let lastSegment = (normalized as NSString).lastPathComponent
    let invalidChars = CharacterSet(charactersIn: "/\\:*?\"<>|\0").union(.controlCharacters)
    let cleaned = lastSegment
      .components(separatedBy: invalidChars)
      .joined(separator: "_")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    if cleaned.isEmpty || cleaned == "." || cleaned == ".." {
      return fallback
    }
    return cleaned
  }

  static func resolvePreferredTypeIdentifier(for provider: NSItemProvider) -> String {
    if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
      return UTType.fileURL.identifier
    }
    if provider.hasItemConformingToTypeIdentifier(UTType.folder.identifier) {
      return UTType.folder.identifier
    }
    for typeId in provider.registeredTypeIdentifiers {
      if let utType = UTType(typeId), utType.conforms(to: .item) {
        return typeId
      }
    }
    return provider.registeredTypeIdentifiers.first ?? UTType.item.identifier
  }

  static func serializeURL(_ url: URL, depth: Int) -> [String: Any?] {
    let keys: Set<URLResourceKey> = [.nameKey, .isDirectoryKey, .fileSizeKey, .contentTypeKey]
    let values = try? url.resourceValues(forKeys: keys)
    let isDirectory = values?.isDirectory ?? false
    let name = values?.name ?? url.lastPathComponent
    var size = values?.fileSize ?? 0
    let mimeType = values?.contentType?.preferredMIMEType

    var children: [[String: Any?]] = []
    if isDirectory && depth < 3 {
      if let subUrls = try? FileManager.default.contentsOfDirectory(
        at: url,
        includingPropertiesForKeys: Array(keys),
        options: [.skipsHiddenFiles]
      ) {
        children = subUrls.map { serializeURL($0, depth: depth + 1) }
        size = children.reduce(0) { sum, dict in sum + ((dict["size"] as? Int) ?? 0) }
      }
    }

    return [
      "name": name,
      "path": url.path,
      "uri": url.absoluteString,
      "isDirectory": isDirectory,
      "size": size,
      "mimeType": mimeType,
      "children": children
    ]
  }
}
