import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_drag_drop/xue_hua_navite_drag_drop.dart';

import 'drag_drop_demo_service.dart';

/// Page controller for the Drop-In workspace and item detail stream preview.
class DropInController extends WireController {
  late final DragDropDemoService service;
  late final FlutterSignal<String?> previewText;
  late final FlutterSignal<String?> previewError;
  late final FlutterSignal<bool> isLoadingPreview;
  late final FlutterSignal<int?> previewedIndex;

  @override
  void onInit() {
    super.onInit();
    service = Wire.find<DragDropDemoService>();
    previewText = createSignal<String?>(null);
    previewError = createSignal<String?>(null);
    isLoadingPreview = createSignal<bool>(false);
    previewedIndex = createSignal<int?>(null);
  }

  GlobalKey get dropRegionKey => service.dropRegionKey;
  FlutterSignal<bool> get isHovering => service.isHovering;
  FlutterSignal<Offset?> get hoverPosition => service.hoverPosition;
  ListSignal<DropItem> get droppedItems => service.droppedItems;

  void onDragEnter(NativeDragEvent event) => service.handleDragEnter(event);
  void onDragUpdate(NativeDragEvent event) => service.handleDragUpdate(event);
  void onDragExit() => service.handleDragExit();

  void onPerformDrop(NativeDropEvent event) {
    resetPreview();
    service.handlePerformDrop(event);
  }

  void clearDroppedItems() {
    resetPreview();
    service.clearDroppedItems();
  }

  DropItem? itemAt(int index) {
    final items = service.droppedItems.value;
    if (index < 0 || index >= items.length) {
      return null;
    }
    return items[index];
  }

  void resetPreview() {
    previewText.value = null;
    previewError.value = null;
    isLoadingPreview.value = false;
    previewedIndex.value = null;
  }

  Future<void> loadHeadPreview(DropItem item, int index) async {
    isLoadingPreview.value = true;
    previewError.value = null;
    previewText.value = null;
    previewedIndex.value = index;
    try {
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in item.openRead(0, 256)) {
        buffer.add(chunk);
      }
      final bytes = buffer.takeBytes();
      if (bytes.isEmpty) {
        previewText.value = '（空文件或无法读取字节）';
      } else {
        final decoded = utf8.decode(bytes, allowMalformed: true);
        final hexHead = bytes
            .take(24)
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join(' ');
        previewText.value =
            '已读取 ${bytes.length} 字节\nHEX 前 24 字节: $hexHead\n\n文本内容:\n$decoded';
      }
    } catch (e) {
      previewError.value = '读取预览失败：$e';
    } finally {
      isLoadingPreview.value = false;
    }
  }

  Future<List<DragOutItem>> buildDragOutForDropItem(DropItem item) async {
    final path = item.path;
    if (path != null && path.isNotEmpty) {
      return <DragOutItem>[
        DragOutItem.file(
          filePath: path,
          fileName: item.name,
          mimeType: item.mimeType,
        ),
      ];
    }
    final bytes = await item.readAsBytes();
    if (bytes.isEmpty) {
      return const <DragOutItem>[];
    }
    return <DragOutItem>[
      DragOutItem.memory(
        fileName: item.name,
        mimeType: item.mimeType,
        bytesProvider: () async => bytes,
      ),
    ];
  }
}
