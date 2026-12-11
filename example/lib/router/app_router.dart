import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import '../pages/drag_out/drag_out_page.dart';
import '../pages/drop_in/drop_in_page.dart';
import '../pages/drop_in/drop_item_detail_page.dart';
import 'app_shell.dart';

/// Creates the application [AdaptiveRouter] with two top-level branches:
/// `/drop-in` (with `:index` detail sub-route) and `/drag-out`.
AdaptiveRouter createAppRouter() {
  return AdaptiveRouter(
    initialLocation: '/drop-in',
    routes: <AdaptiveRouteBase>[
      AdaptiveShellRoute(
        builder:
            (BuildContext context, AdaptiveShellState shell, Widget child) {
              return AppShell(shell: shell, child: child);
            },
        branches: <AdaptiveBranch>[
          AdaptiveBranch(
            initialLocation: '/drop-in',
            routes: <AdaptiveRoute>[
              AdaptiveRoute(
                path: '/drop-in',
                title: (_) => '拖入文件',
                builder: (BuildContext context, AdaptiveRouteState state) {
                  return const DropInPage();
                },
                routes: <AdaptiveRoute>[
                  AdaptiveRoute(
                    path: ':index',
                    title: (AdaptiveRouteState state) =>
                        '文件详情 #${state.pathParameters['index'] ?? ''}',
                    builder: (BuildContext context, AdaptiveRouteState state) {
                      final raw = state.pathParameters['index'] ?? '0';
                      final parsed = int.tryParse(raw) ?? -1;
                      return DropItemDetailPage(itemIndex: parsed);
                    },
                  ),
                ],
              ),
            ],
          ),
          AdaptiveBranch(
            initialLocation: '/drag-out',
            routes: <AdaptiveRoute>[
              AdaptiveRoute(
                path: '/drag-out',
                title: (_) => '拖出文件',
                builder: (BuildContext context, AdaptiveRouteState state) {
                  return const DragOutPage();
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
