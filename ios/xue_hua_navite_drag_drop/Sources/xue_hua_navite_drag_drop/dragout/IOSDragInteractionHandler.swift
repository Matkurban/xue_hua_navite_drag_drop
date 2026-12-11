import Flutter
import UIKit
import UniformTypeIdentifiers

/// Handles iOS `UIDragInteractionDelegate` outbound drag sessions and async file writes.
final class IOSDragInteractionHandler: NSObject, UIDragInteractionDelegate {
  private weak var channel: FlutterMethodChannel?
  private weak var attachedView: UIView?
  private var dragInteraction: UIDragInteraction?
  private var pendingDragOutItems: [[String: Any]] = []

  init(channel: FlutterMethodChannel) {
    self.channel = channel
    super.init()
  }

  func attach(to view: UIView) {
    if attachedView === view, attachedView?.window != nil, dragInteraction != nil {
      return
    }
    if let oldView = attachedView, let existing = dragInteraction {
      oldView.removeInteraction(existing)
    }
    pendingDragOutItems = []
    let interaction = UIDragInteraction(delegate: self)
    interaction.isEnabled = true
    view.addInteraction(interaction)
    attachedView = view
    dragInteraction = interaction
  }

  func prepareDragOut(items: [[String: Any]]) -> Bool {
    pendingDragOutItems = []
    guard attachedView?.window != nil, !items.isEmpty else {
      return false
    }

    var validItems: [[String: Any]] = []
    for item in items {
      let filePath = item["filePath"] as? String
      let isAsync = (item["isAsync"] as? Bool) ?? (filePath == nil || (filePath?.isEmpty ?? true))
      if !isAsync {
        guard let path = filePath, !path.isEmpty,
              FileManager.default.fileExists(atPath: path) else {
          continue
        }
      }
      validItems.append(item)
    }

    if validItems.isEmpty {
      return false
    }
    pendingDragOutItems = validItems
    return true
  }

  func dragInteraction(
    _ interaction: UIDragInteraction,
    itemsForBeginning session: UIDragSession
  ) -> [UIDragItem] {
    guard !pendingDragOutItems.isEmpty else {
      return []
    }
    let itemsToDrag = pendingDragOutItems
    pendingDragOutItems = []

    var uiDragItems: [UIDragItem] = []
    for (idx, item) in itemsToDrag.enumerated() {
      let rawName = (item["fileName"] as? String) ?? "file_\(idx)"
      let safeName = IOSDropItemSerializer.sanitizeFileName(rawName, fallback: "file_\(idx)")
      let filePath = item["filePath"] as? String
      let isAsync = (item["isAsync"] as? Bool) ?? (filePath == nil || filePath!.isEmpty)
      let itemId = (item["id"] as? String) ?? "id_\(idx)"

      if !isAsync, let path = filePath, !path.isEmpty {
        let fileUrl = URL(fileURLWithPath: path)
        if let provider = NSItemProvider(contentsOf: fileUrl) {
          provider.suggestedName = safeName
          uiDragItems.append(UIDragItem(itemProvider: provider))
        }
      } else {
        let ext = (safeName as NSString).pathExtension
        let utType = UTType(filenameExtension: ext) ?? .data
        let provider = NSItemProvider()
        provider.suggestedName = safeName
        provider.registerFileRepresentation(
          forTypeIdentifier: utType.identifier,
          fileOptions: [],
          visibility: .all
        ) { [weak self] completion in
          let exportDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("xue_hua_drag_out_\(UUID().uuidString)", isDirectory: true)
          try? FileManager.default.createDirectory(at: exportDir, withIntermediateDirectories: true)
          let tempUrl = exportDir.appendingPathComponent(safeName)
          DispatchQueue.main.async {
            guard let channel = self?.channel else {
              completion(nil, false, nil)
              return
            }
            channel.invokeMethod(
              "onRequestAsyncFileWrite",
              arguments: [
                "id": itemId,
                "destinationPath": tempUrl.path
              ]
            ) { response in
              if let ok = response as? Bool, ok {
                completion(tempUrl, false, nil)
              } else {
                completion(nil, false, nil)
              }
            }
          }
          return nil
        }
        uiDragItems.append(UIDragItem(itemProvider: provider))
      }
    }
    return uiDragItems
  }

  func dragInteraction(
    _ interaction: UIDragInteraction,
    session: UIDragSession,
    didEndWith operation: UIDropOperation
  ) {
    pendingDragOutItems = []
    let success = operation != .cancel && operation != .forbidden
    channel?.invokeMethod("onDragOutEnded", arguments: ["success": success])
  }
}
