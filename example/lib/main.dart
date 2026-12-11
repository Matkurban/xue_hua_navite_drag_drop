import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import 'driver_bridge.dart';
import 'router/app_router.dart';
import 'state/drag_drop_demo_service.dart';

/// Registers the shared [DragDropDemoService] and attaches [DriverBridge].
void ensureDemoDependencies() {
  final service = Wire.isRegistered<DragDropDemoService>()
      ? Wire.find<DragDropDemoService>()
      : Wire.put<DragDropDemoService>(DragDropDemoService());
  DriverBridge.attachService(service);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ensureDemoDependencies();
  runApp(MyApp(router: createAppRouter()));
}

class MyApp extends StatelessWidget {
  MyApp({super.key, AdaptiveRouter? router})
    : router = router ?? createAppRouter();

  final AdaptiveRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'XueHua Native Drag & Drop Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      routerConfig: router,
    );
  }
}
