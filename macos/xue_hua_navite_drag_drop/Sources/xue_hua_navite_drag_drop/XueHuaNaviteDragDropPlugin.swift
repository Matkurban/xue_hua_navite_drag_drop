import Cocoa
import FlutterMacOS

public class XueHuaNaviteDragDropPlugin: NSObject, FlutterPlugin {
  private let registrar: FlutterPluginRegistrar?
  private let channel: FlutterMethodChannel?
  private var dropTargetView: MacOSDropTargetView?
  private var currentDragOperation: NSDragOperation = .copy
  private lazy var dragOutSession: MacOSDragOutSession? = {
    guard let channel = channel else { return nil }
    return MacOSDragOutSession(channel: channel)
  }()

  public override init() {
    self.registrar = nil
    self.channel = nil
    super.init()
  }

  init(registrar: FlutterPluginRegistrar, channel: FlutterMethodChannel) {
    self.registrar = registrar
    self.channel = channel
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "xue_hua_navite_drag_drop",
      binaryMessenger: registrar.messenger
    )
    let instance = XueHuaNaviteDragDropPlugin(registrar: registrar, channel: channel)
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  private func resolveFlutterView() -> NSView? {
    if let view = registrar?.view {
      return view
    }
    return NSApp?.mainWindow?.contentView ?? NSApp?.windows.first?.contentView
  }

  private func attachDropTargetIfNeeded() {
    if let existing = dropTargetView, existing.superview != nil {
      return
    }
    dropTargetView?.removeFromSuperview()
    dropTargetView = nil

    guard let channel = channel,
          let hostView = resolveFlutterView() else {
      return
    }
    let overlay = MacOSDropTargetView(frame: hostView.bounds, channel: channel)
    overlay.currentDragOperation = currentDragOperation
    hostView.addSubview(overlay, positioned: .above, relativeTo: nil)
    dropTargetView = overlay
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "initDragDrop":
      DispatchQueue.main.async { [weak self] in
        self?.attachDropTargetIfNeeded()
        result(nil)
      }

    case "setDropEffect":
      if let args = call.arguments as? [String: Any],
         let op = args["operation"] as? String {
        switch op {
        case "none":
          currentDragOperation = []
        case "move":
          currentDragOperation = .move
        case "link":
          currentDragOperation = .link
        default:
          currentDragOperation = .copy
        }
        dropTargetView?.currentDragOperation = currentDragOperation
      }
      result(nil)

    case "startDragOut":
      attachDropTargetIfNeeded()
      guard let hostView = resolveFlutterView(),
            let session = dragOutSession,
            let args = call.arguments as? [String: Any],
            let items = args["items"] as? [[String: Any]] else {
        result(false)
        return
      }
      let x = (args["x"] as? Double) ?? 0.0
      let y = (args["y"] as? Double) ?? 0.0
      let started = session.startDragSession(
        in: hostView,
        items: items,
        flutterPosition: NSPoint(x: x, y: y)
      )
      result(started)

    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
