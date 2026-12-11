import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';
import 'package:xue_hua_navite_drag_drop/xue_hua_navite_drag_drop.dart';

import 'drag_drop_demo_service.dart';

/// Page controller for the Drag-Out workspace.
class DragOutController extends WireController {
  late final DragDropDemoService service;

  @override
  void onInit() {
    super.onInit();
    service = Wire.find<DragDropDemoService>();
  }

  ListSignal<PlatformFile> get pickedFiles => service.pickedFiles;
  FlutterSignal<String> get dragOutStatus => service.dragOutStatus;
  FlutterSignal<String?> get pickerError => service.pickerError;

  Future<void> pickSingleFile() => service.pickSingleFile();
  Future<void> pickMultipleFiles() => service.pickMultipleFiles();
  void clearPickedFiles() => service.clearPickedFiles();

  Future<List<DragOutItem>> buildPickedItems() =>
      service.buildPickedDragOutItems();

  Future<List<DragOutItem>> buildMemoryItems() =>
      service.buildMemoryDragOutItems();

  Future<List<DragOutItem>> buildAsyncFileItems() =>
      service.buildAsyncFileDragOutItems();

  void onDragStarted(String label) => service.markDragOutStarted(label);
  void onDragCompleted(bool success) => service.markDragOutCompleted(success);
}
