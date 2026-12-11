import Flutter
import UIKit
import UniformTypeIdentifiers

/// Handles iOS `UIDropInteractionDelegate` events and concurrent drop file staging.
final class IOSDropInteractionHandler: NSObject, UIDropInteractionDelegate {
  private weak var channel: FlutterMethodChannel?
  private weak var attachedView: UIView?
  private var dropInteraction: UIDropInteraction?
  var currentProposalOperation: UIDropOperation = .copy

  init(channel: FlutterMethodChannel) {
    self.channel = channel
    super.init()
  }

  func attach(to view: UIView) {
    if attachedView === view, attachedView?.window != nil, dropInteraction != nil {
      return
    }
    if let oldView = attachedView, let existing = dropInteraction {
      oldView.removeInteraction(existing)
    }
    let interaction = UIDropInteraction(delegate: self)
    view.addInteraction(interaction)
    attachedView = view
    dropInteraction = interaction
  }

  func dropInteraction(
    _ interaction: UIDropInteraction,
    canHandle session: UIDropSession
  ) -> Bool {
    return session.hasItemsConforming(toTypeIdentifiers: [
      UTType.item.identifier,
      UTType.folder.identifier,
      UTType.content.identifier
    ])
  }

  func dropInteraction(
    _ interaction: UIDropInteraction,
    sessionDidEnter session: UIDropSession
  ) {
    guard let view = interaction.view else { return }
    let pt = session.location(in: view)
    channel?.invokeMethod("onDragEntered", arguments: ["x": pt.x, "y": pt.y])
  }

  func dropInteraction(
    _ interaction: UIDropInteraction,
    sessionDidUpdate session: UIDropSession
  ) -> UIDropProposal {
    if let view = interaction.view {
      let pt = session.location(in: view)
      channel?.invokeMethod("onDragUpdated", arguments: ["x": pt.x, "y": pt.y])
    }
    return UIDropProposal(operation: currentProposalOperation)
  }

  func dropInteraction(
    _ interaction: UIDropInteraction,
    sessionDidExit session: UIDropSession
  ) {
    channel?.invokeMethod("onDragExited", arguments: nil)
  }

  func dropInteraction(
    _ interaction: UIDropInteraction,
    performDrop session: UIDropSession
  ) {
    guard let view = interaction.view else { return }
    let pt = session.location(in: view)
    let group = DispatchGroup()
    let lock = NSLock()
    var serializedItems: [[String: Any?]] = []

    let tempRoot = FileManager.default.temporaryDirectory
      .appendingPathComponent("xue_hua_drop_\(UUID().uuidString)", isDirectory: true)
    try? FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)

    for (index, dragItem) in session.items.enumerated() {
      let provider = dragItem.itemProvider
      let typeId = IOSDropItemSerializer.resolvePreferredTypeIdentifier(for: provider)
      group.enter()
      provider.loadFileRepresentation(forTypeIdentifier: typeId) { url, _ in
        defer { group.leave() }
        guard let sourceUrl = url else { return }
        let itemDir = tempRoot.appendingPathComponent("\(index)", isDirectory: true)
        try? FileManager.default.createDirectory(at: itemDir, withIntermediateDirectories: true)
        let safeName = IOSDropItemSerializer.sanitizeFileName(
          sourceUrl.lastPathComponent,
          fallback: "dropped_\(index)"
        )
        let destUrl = itemDir.appendingPathComponent(safeName)
        try? FileManager.default.removeItem(at: destUrl)
        do {
          try FileManager.default.copyItem(at: sourceUrl, to: destUrl)
          let serialized = IOSDropItemSerializer.serializeURL(destUrl, depth: 0)
          lock.lock()
          serializedItems.append(serialized)
          lock.unlock()
        } catch {
          // Ignore unreadable item.
        }
      }
    }

    group.notify(queue: .main) { [weak self] in
      self?.channel?.invokeMethod("onPerformDrop", arguments: [
        "x": pt.x,
        "y": pt.y,
        "items": serializedItems
      ])
    }
  }
}
