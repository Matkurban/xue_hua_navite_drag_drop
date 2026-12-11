import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_drag_drop/xue_hua_navite_drag_drop.dart';

import '../../state/drag_out_controller.dart';
import '../widgets/file_size_formatter.dart';
import '../widgets/section_card.dart';
import '../widgets/status_banner.dart';

/// Drag-out demonstration page covering Mode A (picked local files via
/// `xue_hua_file_operations`), Mode B1 (`DragOutItem.memory`), and Mode B2
/// (`DragOutItem.asyncFile`).
class DragOutPage extends WireView<DragOutController> {
  const DragOutPage({super.key});

  @override
  DragOutController wire() => DragOutController();

  @override
  Widget build(BuildContext context) {
    final ctrl = controllerOf(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('XueHua 原生拖拽演示 · 拖出文件')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SignalBuilder(
            builder: (context) {
              final status = ctrl.dragOutStatus.value;
              final active = status.startsWith('拖拽中');
              return StatusBanner(
                icon: active ? Icons.open_with : Icons.outbox_outlined,
                message: status,
                textKey: const ValueKey('drag_out_status'),
                isHighlighted: active,
              );
            },
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: '模式 A：选择本地文件后拖出',
            subtitle: '通过 xue_hua_file_operations 选择单/多文件，再按住下方卡片拖出',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      key: const ValueKey('pick_single_file_btn'),
                      onPressed: ctrl.pickSingleFile,
                      icon: const Icon(Icons.file_open_outlined, size: 18),
                      label: const Text('选择单个文件'),
                    ),
                    FilledButton.tonalIcon(
                      key: const ValueKey('pick_multi_files_btn'),
                      onPressed: ctrl.pickMultipleFiles,
                      icon: const Icon(Icons.library_add_outlined, size: 18),
                      label: const Text('选择多个文件'),
                    ),
                    SignalBuilder(
                      builder: (context) {
                        if (ctrl.pickedFiles.value.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return TextButton.icon(
                          onPressed: ctrl.clearPickedFiles,
                          icon: const Icon(Icons.clear, size: 18),
                          label: const Text('清除选择'),
                        );
                      },
                    ),
                  ],
                ),
                SignalBuilder(
                  builder: (context) {
                    final error = ctrl.pickerError.value;
                    if (error == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        error,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                SignalBuilder(
                  builder: (context) {
                    final files = ctrl.pickedFiles.value;
                    return NativeDraggable(
                      key: const ValueKey('drag_out_local'),
                      enabled: files.isNotEmpty,
                      itemsBuilder: ctrl.buildPickedItems,
                      onDragStarted: () =>
                          ctrl.onDragStarted('已选本地文件 (${files.length} 个)'),
                      onDragCompleted: ctrl.onDragCompleted,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: files.isEmpty
                              ? theme.colorScheme.surfaceContainerLow
                              : theme.colorScheme.primaryContainer.withValues(
                                  alpha: 0.4,
                                ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: files.isEmpty
                                ? theme.colorScheme.outlineVariant
                                : theme.colorScheme.primary,
                          ),
                        ),
                        child: files.isEmpty
                            ? Row(
                                children: [
                                  Icon(
                                    Icons.touch_app_outlined,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text('请先点击上方按钮选择本地文件，选中后可按住此卡片拖出'),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.drag_indicator,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '按住此卡片拖出以下 ${files.length} 个文件',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  for (final file in files)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.insert_drive_file_outlined,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              file.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            formatFileSize(file.size),
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: '模式 B：按需生成文件拖出',
            subtitle: '无需预先落盘，拖拽时即时生成文本或异步写入 JSON 文件',
            child: Column(
              children: [
                _DragOutModeTile(
                  draggableKey: const ValueKey('drag_out_memory'),
                  icon: Icons.memory_outlined,
                  title: '内存生成文件：xue_hua_note.txt',
                  subtitle: 'DragOutItem.memory · 按住拖到桌面即时生成文本',
                  itemsBuilder: ctrl.buildMemoryItems,
                  onDragStarted: () => ctrl.onDragStarted('xue_hua_note.txt'),
                  onDragCompleted: ctrl.onDragCompleted,
                ),
                const SizedBox(height: 12),
                _DragOutModeTile(
                  draggableKey: const ValueKey('drag_out_async'),
                  icon: Icons.data_object_outlined,
                  title: '异步写入文件：xue_hua_report.json',
                  subtitle: 'DragOutItem.asyncFile · 按住拖到桌面异步写入 JSON',
                  itemsBuilder: ctrl.buildAsyncFileItems,
                  onDragStarted: () =>
                      ctrl.onDragStarted('xue_hua_report.json'),
                  onDragCompleted: ctrl.onDragCompleted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DragOutModeTile extends StatelessWidget {
  const _DragOutModeTile({
    required this.draggableKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.itemsBuilder,
    required this.onDragStarted,
    required this.onDragCompleted,
  });

  final Key draggableKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final Future<List<DragOutItem>> Function() itemsBuilder;
  final VoidCallback onDragStarted;
  final void Function(bool success) onDragCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return NativeDraggable(
      key: draggableKey,
      itemsBuilder: itemsBuilder,
      onDragStarted: onDragStarted,
      onDragCompleted: onDragCompleted,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.secondary.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.secondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.drag_indicator,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
