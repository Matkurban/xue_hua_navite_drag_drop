import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_drag_drop/xue_hua_navite_drag_drop.dart';

import '../../state/drop_in_controller.dart';
import '../widgets/file_size_formatter.dart';
import '../widgets/section_card.dart';

/// Detail sub-page showing metadata, folder children, streaming head preview,
/// and quick drag-out for a dropped item.
class DropItemDetailPage extends WireView<DropInController> {
  const DropItemDetailPage({super.key, required this.itemIndex});

  final int itemIndex;

  @override
  bool get isolated => true;

  @override
  DropInController wire() => DropInController();

  @override
  Widget build(BuildContext context) {
    final ctrl = controllerOf(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('拖入项详情')),
      body: SignalBuilder(
        builder: (context) {
          final item = ctrl.itemAt(itemIndex);
          if (item == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('未找到对应拖入项，可能已被清空。'),
              ),
            );
          }

          final isCurrentPreview = ctrl.previewedIndex.value == itemIndex;
          final loading = isCurrentPreview && ctrl.isLoadingPreview.value;
          final preview = isCurrentPreview ? ctrl.previewText.value : null;
          final error = isCurrentPreview ? ctrl.previewError.value : null;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: item.name,
                subtitle: item.isDirectory ? '文件夹' : '文件',
                child: Column(
                  children: [
                    _MetadataRow(label: '名称', value: item.name),
                    _MetadataRow(
                      label: '类型',
                      value: item.isDirectory
                          ? '文件夹'
                          : (item.mimeType ?? 'application/octet-stream'),
                    ),
                    _MetadataRow(label: '大小', value: formatFileSize(item.size)),
                    _MetadataRow(label: '路径', value: item.path ?? '（无本地路径）'),
                    if (item.uri != null && item.uri!.isNotEmpty)
                      _MetadataRow(label: 'URI', value: item.uri!),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (item.isDirectory)
                SectionCard(
                  title: '子项列表 (${item.children.length})',
                  child: item.children.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('此文件夹下暂无可见子项'),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: item.children.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, childIndex) {
                            final child = item.children[childIndex];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                child.isDirectory
                                    ? Icons.folder_outlined
                                    : Icons.description_outlined,
                              ),
                              title: Text(child.name),
                              subtitle: Text(
                                child.isDirectory
                                    ? '子文件夹 · ${child.children.length} 项'
                                    : formatFileSize(child.size),
                              ),
                            );
                          },
                        ),
                )
              else ...[
                SectionCard(
                  title: '流式读取预览',
                  subtitle: '调用 openRead(0, 256) 读取文件前 256 字节',
                  trailing: FilledButton.tonalIcon(
                    onPressed: loading
                        ? null
                        : () => ctrl.loadHeadPreview(item, itemIndex),
                    icon: const Icon(Icons.preview_outlined, size: 18),
                    label: const Text('读取前 256 字节预览'),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: LinearProgressIndicator(),
                        )
                      else if (error != null)
                        Text(
                          error,
                          style: TextStyle(color: theme.colorScheme.error),
                        )
                      else if (preview != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: SelectableText(
                            preview,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        Text(
                          '点击上方按钮测试流式分块读取。',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: '快捷拖出',
                  subtitle: '按住下方卡片直接将此文件拖出到桌面或其他应用',
                  child: NativeDraggable(
                    itemsBuilder: () => ctrl.buildDragOutForDropItem(item),
                    onDragStarted: () =>
                        ctrl.service.markDragOutStarted(item.name),
                    onDragCompleted: ctrl.service.markDragOutCompleted,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.45,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.drag_indicator,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '按住拖出：${item.name}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
