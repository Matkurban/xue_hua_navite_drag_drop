import Flutter
import UIKit

public class XueHuaNaviteDragDropPlugin: NSObject, FlutterPlugin {
  private let channel: FlutterMethodChannel?
  private weak var hostView: UIView?
  private let dropHandler: IOSDropInteractionHandler?
  private let dragHandler: IOSDragInteractionHandler?

  public override init() {
    self.channel = nil
    self.dropHandler = nil
    self.dragHandler = nil
    super.init()
  }

  init(channel: FlutterMethodChannel) {
    self.channel = channel
    self.dropHandler = IOSDropInteractionHandler(channel: channel)
    self.dragHandler = IOSDragInteractionHandler(channel: channel)
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "xue_hua_navite_drag_drop",
      binaryMessenger: registrar.messenger()
    )
    let instance = XueHuaNaviteDragDropPlugin(channel: channel)
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  private func resolveRootView() -> UIView? {
    if let view = hostView, view.window != nil {
      return view
    }
    hostView = nil
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    for scene in scenes {
      if let keyWindow = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first,
         let rootVC = keyWindow.rootViewController {
        hostView = rootVC.view
        return rootVC.view
      }
    }
    return nil
  }

  private func attachInteractionsIfNeeded() {
    guard let view = resolveRootView() else {
      return
    }
    dropHandler?.attach(to: view)
    dragHandler?.attach(to: view)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "initDragDrop":
      DispatchQueue.main.async { [weak self] in
        self?.attachInteractionsIfNeeded()
        result(nil)
      }

    case "setDropEffect":
      if let args = call.arguments as? [String: Any],
         let op = args["operation"] as? String {
        switch op {
        case "none":
          dropHandler?.currentProposalOperation = .forbidden
        case "move":
          dropHandler?.currentProposalOperation = .move
        default:
          dropHandler?.currentProposalOperation = .copy
        }
      }
      result(nil)

    case "startDragOut":
      attachInteractionsIfNeeded()
      guard let args = call.arguments as? [String: Any],
            let items = args["items"] as? [[String: Any]],
            let dragHandler = dragHandler else {
        result(false)
        return
      }
      result(dragHandler.prepareDragOut(items: items))

    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
