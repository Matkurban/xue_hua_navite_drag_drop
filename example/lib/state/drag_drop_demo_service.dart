import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';
import 'package:xue_hua_navite_drag_drop/xue_hua_navite_drag_drop.dart';

/// Global reactive state service shared across all demo pages and driver hooks.
class DragDropDemoService extends WireService {
  /// Global key attached to the primary [NativeDropRegion] for driver hit testing.
  final GlobalKey dropRegionKey = GlobalKey();

  late final FlutterSignal<bool> isHovering;
  late final FlutterSignal<Offset?> hoverPosition;
  late final ListSignal<DropItem> droppedItems;
  late final ListSignal<PlatformFile> pickedFiles;
  late final FlutterSignal<String> dragOutStatus;
  late final FlutterSignal<String?> pickerError;

  @override
  void onInit() {
    super.onInit();
    isHovering = createSignal<bool>(false);
    hoverPosition = createSignal<Offset?>(null);
    droppedItems = createListSignal<DropItem>(<DropItem>[]);
    pickedFiles = createListSignal<PlatformFile>(<PlatformFile>[]);
    dragOutStatus = createSignal<String>('待机：等待拖出操作');
    pickerError = createSignal<String?>(null);
  }

  void handleDragEnter(NativeDragEvent event) {
    isHovering.value = true;
    hoverPosition.value = event.localPosition;
  }

  void handleDragUpdate(NativeDragEvent event) {
    isHovering.value = true;
    hoverPosition.value = event.localPosition;
  }

  void handleDragExit() {
    isHovering.value = false;
    hoverPosition.value = null;
  }

  void handlePerformDrop(NativeDropEvent event) {
    isHovering.value = false;
    hoverPosition.value = null;
    droppedItems.value = List<DropItem>.of(event.items);
  }

  void clearDroppedItems() {
    droppedItems.value = <DropItem>[];
  }

  void markDragOutStarted(String sourceLabel) {
    dragOutStatus.value = '拖拽中：$sourceLabel';
  }

  void markDragOutCompleted(bool success) {
    dragOutStatus.value = success ? '成功：文件已拖出到目标位置' : '已取消：未完成拖出';
  }

  Future<void> pickSingleFile() async {
    pickerError.value = null;
    try {
      final file = await XueHuaFileOperations.instance.pickFile(
        withData: kIsWeb,
        dialogTitle: '选择要拖出的单个文件',
      );
      if (file != null) {
        pickedFiles.value = <PlatformFile>[file];
      }
    } on FileOperationsException catch (e) {
      pickerError.value = '选择文件失败 (${e.code.name})：${e.message}';
    } catch (e) {
      pickerError.value = '选择文件异常：$e';
    }
  }

  Future<void> pickMultipleFiles() async {
    pickerError.value = null;
    try {
      final files = await XueHuaFileOperations.instance.pickFiles(
        withData: kIsWeb,
        dialogTitle: '选择要拖出的多个文件',
      );
      if (files != null && files.isNotEmpty) {
        pickedFiles.value = List<PlatformFile>.of(files);
      }
    } on FileOperationsException catch (e) {
      pickerError.value = '选择多个文件失败 (${e.code.name})：${e.message}';
    } catch (e) {
      pickerError.value = '选择多个文件异常：$e';
    }
  }

  void clearPickedFiles() {
    pickedFiles.value = <PlatformFile>[];
    pickerError.value = null;
  }

  Future<List<DragOutItem>> buildPickedDragOutItems() async {
    final result = <DragOutItem>[];
    for (final file in pickedFiles.value) {
      final localPath = file.path;
      if (localPath != null && localPath.isNotEmpty) {
        result.add(DragOutItem.file(filePath: localPath, fileName: file.name));
      } else if (file.bytes != null) {
        final bytes = file.bytes!;
        result.add(
          DragOutItem.memory(
            fileName: file.name,
            bytesProvider: () async => bytes,
          ),
        );
      }
    }
    return result;
  }

  Future<List<DragOutItem>> buildMemoryDragOutItems() async {
    final content =
        'XueHua Native Drag & Drop 内存生成示例\n生成时间: ${DateTime.now().toIso8601String()}\n';
    final bytes = Uint8List.fromList(utf8.encode(content));
    return <DragOutItem>[
      DragOutItem.memory(
        fileName: 'xue_hua_note.txt',
        mimeType: 'text/plain',
        bytesProvider: () async => bytes,
      ),
    ];
  }

  Future<List<DragOutItem>> buildAsyncFileDragOutItems() async {
    final payload = const JsonEncoder.withIndent('  ')
        .convert(<String, Object?>{
          'plugin': 'xue_hua_navite_drag_drop',
          'mode': 'asyncFile',
          'generatedAt': DateTime.now().toIso8601String(),
          'droppedCount': droppedItems.value.length,
        });
    final bytes = Uint8List.fromList(utf8.encode(payload));
    return <DragOutItem>[
      DragOutItem.asyncFile(
        fileName: 'xue_hua_report.json',
        mimeType: 'application/json',
        webBytesProvider: () async => bytes,
        onWriteFile: (String targetPath) async {
          final file = File(targetPath);
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes, flush: true);
        },
      ),
    ];
  }
}
