import Cocoa
import FlutterMacOS
import UniformTypeIdentifiers

/// Resolves and proportionally scales drag preview images for macOS outbound drags.
enum MacOSDragPreviewResolver {
  static func resolvePreviewImage(
    item: [String: Any],
    fileName: String,
    filePath: String?
  ) -> NSImage {
    if let typedData = item["previewImage"] as? FlutterStandardTypedData,
       let image = NSImage(data: typedData.data) {
      let maxSide: CGFloat = 120.0
      if image.size.width > maxSide || image.size.height > maxSide {
        let ratio = min(maxSide / image.size.width, maxSide / image.size.height)
        image.size = NSSize(width: image.size.width * ratio, height: image.size.height * ratio)
      }
      return image
    }
    if let path = filePath, FileManager.default.fileExists(atPath: path) {
      let icon = NSWorkspace.shared.icon(forFile: path)
      icon.size = NSSize(width: 64, height: 64)
      return icon
    }
    let ext = (fileName as NSString).pathExtension
    let utType = UTType(filenameExtension: ext) ?? .data
    let icon = NSWorkspace.shared.icon(for: utType)
    icon.size = NSSize(width: 64, height: 64)
    return icon
  }
}
