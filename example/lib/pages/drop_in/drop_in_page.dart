import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';
import 'package:xue_hua_navite_drag_drop/xue_hua_navite_drag_drop.dart';

import '../../state/drop_in_controller.dart';
import '../widgets/file_size_formatter.dart';
import '../widgets/section_card.dart';
import '../widgets/status_banner.dart';

/// Primary drop-in page hosting [NativeDropRegion] and the list of dropped items.
class DropInPage extends WireView<DropInController> {
  const DropInPage({super.key});

  @override
  DropInController wire() => DropInController();

  @override
  Widget build(BuildContext context) {
    final ctrl = controllerOf(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('XueHua 原生拖拽演示 · 拖入文件', key: ValueKey('app_title')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const StatusBanner(
            icon: Icons.info_outline,
            message: '从桌面、访达或文件资源管理器拖拽任意文件或文件夹到下方区域即可接收。',
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: '文件拖入区',
            subtitle: '支持单文件、多文件及文件夹递归解析',
            child: NativeDropRegion(
              key: const ValueKey('drop_region'),
              onDragEnter: ctrl.onDragEnter,
              onDragUpdate: ctrl.onDragUpdate,
              onDragExit: ctrl.onDragExit,
              onPerformDrop: ctrl.onPerformDrop,
              child: SignalBuilder(
                builder: (context) {
                  final hovering = ctrl.isHovering.value;
                  final pos = ctrl.hoverPosition.value;
                  final colors = Theme.of(context).colorScheme;
                  return AnimatedContainer(
                    key: ctrl.dropRegionKey,
                    duration: const Duration(milliseconds: 160),
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 168),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: hovering
                          ? colors.primaryContainer.withValues(alpha: 0.45)
                          : colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: hovering
                            ? colors.primary
                            : colors.outlineVariant,
                        width: hovering ? 2.5 : 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          hovering
                              ? Icons.file_download_done
                              : Icons.cloud_upload_outlined,
                          size: 44,
                          color: hovering
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          hovering ? '松开鼠标即可接收文件' : '将文件或文件夹拖拽到此处',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: hovering ? colors.primary : colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pos != null
                              ? '悬停坐标: (${pos.dx.toStringAsFixed(0)}, ${pos.dy.toStringAsFixed(0)})'
                              : '等待系统拖拽进入...',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          SignalBuilder(
            builder: (context) {
              final items = ctrl.droppedItems.value;
              return SectionCard(
                title: '已拖入项目 (${items.length})',
                subtitle: '点击任意项目查看详情、子目录或流式预览',
                trailing: items.isEmpty
                    ? null
                    : TextButton.icon(
                        onPressed: ctrl.clearDroppedItems,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('清空'),
                      ),
                child: items.isEmpty
                    ? const Padding(
                        key: ValueKey('drop_placeholder'),
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: Text('暂无已拖入的文件或文件夹')),
                      )
                    : ListView.separated(
                        key: const ValueKey('dropped_list'),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              item.isDirectory
                                  ? Icons.folder_outlined
                                  : Icons.insert_drive_file_outlined,
                              color: item.isDirectory
                                  ? Colors.amber.shade700
                                  : theme.colorScheme.primary,
                            ),
                            title: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              item.isDirectory
                                  ? '文件夹 · ${item.children.length} 个子项 · ${formatFileSize(item.size)}'
                                  : '${item.mimeType ?? '未知类型'} · ${formatFileSize(item.size)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              AdaptiveRouter.of(context)
                                  .pushNamed('/drop-in/$index');
                            },
                          );
                        },
                      ),
              );
            },
          ),
        ],
      ),
    );
  }
}
