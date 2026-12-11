## 1.1.0

* **Dart / Web**:
  * Fix `NativeDraggable` resetting `_isDragging` prematurely in `finally` before the native drag-out session finishes; properly reset on empty items, failed start, completion callback, error, or widget disposal.
  * Guarantee unique `DragOutItem.id` generation with a monotonic counter to avoid same-microsecond collisions.
  * Clamp `DropItem.openRead(start, end)` bounds safely on in-memory `_rawBytes` to prevent `RangeError`.
  * Fix Web `startDragOut` reporting failure (`false`) when no valid exportable items are triggered.
* **Android**:
  * Remove redundant Android `< API 24` (`Build.VERSION_CODES.N`) checks and deprecated `startDrag` fallback branches.
  * Offload `ACTION_DROP` `content://` stream copying to a background executor and release `DragAndDropPermissions` in `finally` to prevent main-thread ANRs.
  * Sanitize dropped and async drag-out filenames against path traversal and isolate items in per-item subdirectories to avoid collisions.
  * Track local drag-out state (`isDragOutActive`) so external drops triggering `ACTION_DRAG_ENDED` do not emit spurious `onDragOutEnded` events.
  * Proportionally scale `BitmapDragShadowBuilder` preview bitmaps within `320px` instead of cropping.
  * Detach `decorView` drag listener and shut down the background executor cleanly on Activity/Engine detach.
  * Refactor Android native sources into single-type-per-file `drop/` and `dragout/` packages.
* **iOS**:
  * Isolate concurrent `performDrop` copies in per-index subdirectories with sanitized filenames and use unique per-session subdirectories for async drag-out temp files.
  * Improve UTI selection (`fileURL`, `folder`, `UTType.item` conformance) before calling `loadFileRepresentation`.
  * Validate `hostView.window != nil` and clear stale pending drag-out items across view changes and session endings.
  * Refactor iOS native sources into single-type-per-file `drop/` and `dragout/` directories.
* **macOS**:
  * Align `macos/xue_hua_navite_drag_drop.podspec` minimum macOS deployment target to `12.0` (matching `Package.swift`).
  * Re-attach `MacOSDropTargetView` if detached from its superview, and validate `view.window` before starting `NSDraggingSession`.
  * Refactor macOS native sources into single-type-per-file `drop/` and `dragout/` directories.
* **Windows**:
  * Guard async `onRequestAsyncFileWrite` callbacks with a shared `alive_` lifetime flag to prevent use-after-free.
  * Pair `OleInitialize` / `OleUninitialize` strictly, revoke previous `IDropTarget` before re-registering, and verify `RegisterDragDrop` success.
  * Mask OLE `pdwEffect` against source-allowed effects, add `pDataObj` null checks in `Drop`, normalize `file:///` URIs to forward slashes, and sanitize async drag-out filenames in unique session subdirectories.
  * Refactor Windows native sources into single-type-per-file `utils/`, `drop/`, and `dragout/` modules and update `CMakeLists.txt`.
* **Linux**:
  * Track `attached_widget` via weak pointer and disconnect all 5 GTK signal handlers on `dispose` to prevent use-after-free.
  * Validate local file existence in Mode A `startDragOut`, check `gtk_drag_begin_with_coordinates` return value, and add `GDK_ACTION_LINK` to `gtk_drag_dest_set`.
  * Refactor Linux native sources into single-type-per-file `drop/` and `dragout/` modules and update `CMakeLists.txt`.
* **Example**:
  * Rebuild `example/` with `xue_hua_adaptive_sliding_layout`, `signal_wire`, and `xue_hua_file_operations`, featuring adaptive Drop-In (`/drop-in`, `/drop-in/:index` with `openRead(0, 256)` preview) and Drag-Out (`/drag-out`) branches.

## 1.0.9

* Example adds `integration_test` coverage (`plugin_integration_test`, `example_ui_driver_test`) and `test_driver/integration_test.dart`.
* Example right panel is wrapped in `SingleChildScrollView` to avoid RenderFlex overflow on smaller iPhone simulators.

## 1.0.8

* Android Mode A `startDragOut` skips empty or missing file paths and returns false when nothing valid remains, aligned with other platforms.
* Android Mode B (`asyncFile` / `memory`) waits for async materialization before returning `startDragOut`, instead of always returning true early.
* Android reports drag-out completion from `ACTION_DRAG_ENDED`; when the OS refuses to start a drag without an active pointer (e.g. flutter_driver), the session is accepted then completed as unsuccessful, matching desktop driver contracts.
* Example flutter_driver coverage adds Mode B `asyncFile`.

## 1.0.7

* macOS and iOS Mode A `startDragOut` skips empty or missing file paths and returns false when nothing valid remains, aligned with Windows and Linux.
* The example sets version 1.0.0+1 so iOS builds have a build name and number.

## 1.0.6

* Windows avoids hanging in `DoDragDrop` when no mouse button is pressed, returning false and ending the drag-out.
* Windows `startDragOut` returns false when there are no valid paths, and skips invalid Mode A empty or missing paths.
* The example adds flutter_driver coverage for empty and missing file cases, and uses system temp paths on Windows.

## 1.0.5

* Linux drag-out stages async and memory items to a temp file so Mode B drag-out works.
* Linux reports drag-end success from the selected GDK action, so cancelled drags are false.
* Linux `startDragOut` returns false when there are no valid URIs.
* The example adds flutter_driver coverage for the drag-drop APIs.

## 1.0.4

* Windows drag-out now offers CF_HDROP so Desktop/Explorer no longer show a no-drop cursor.

## 1.0.3

* Fix Linux builds on CMake 4.x: fetch googletest v1.15.2 instead of release-1.11.0, set policy CMP0135, and allow CMake policy version 3.5 so the example unit tests can configure.

## 1.0.2

* Fix Windows builds with Visual Studio 2026 and Flutter 3.50 beta: raise the CMake policy range, fetch googletest v1.15.2, include `method_result_functions.h`, and silence PIDL alignment warnings that MSVC `/WX` treats as errors.

## 1.0.1

* Add an English README and move the original Chinese documentation to `README.zh-CN.md`, with links between the two.
* On Web, check dropped files with `isA<Blob>()` instead of a Dart `is Blob` runtime check, so the check is consistent across compilers.

## 1.0.0

* impl plugin
