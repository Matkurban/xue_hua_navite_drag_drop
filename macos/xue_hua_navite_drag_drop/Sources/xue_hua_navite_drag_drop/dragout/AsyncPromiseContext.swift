import Foundation

/// Context associated with an `NSFilePromiseProvider` for async file generation on macOS.
final class AsyncPromiseContext {
  let id: String
  let fileName: String

  init(id: String, fileName: String) {
    self.id = id
    self.fileName = fileName
  }
}
