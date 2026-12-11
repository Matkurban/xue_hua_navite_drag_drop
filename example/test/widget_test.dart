import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_drag_drop_example/main.dart';

void main() {
  setUp(() async {
    await Wire.resetAsync(clearPermanent: true);
    ensureDemoDependencies();
  });

  tearDown(() async {
    await Wire.resetAsync(clearPermanent: true);
  });

  testWidgets('Verify drop-in and drag-out branches render and navigate', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('app_title')), findsOneWidget);
    expect(find.byKey(const ValueKey('drop_region')), findsOneWidget);
    expect(find.byKey(const ValueKey('drop_placeholder')), findsOneWidget);

    await tester.tap(find.text('拖出文件'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('drag_out_status')), findsOneWidget);
    expect(find.byKey(const ValueKey('drag_out_local')), findsOneWidget);
    expect(find.byKey(const ValueKey('drag_out_memory')), findsOneWidget);
    expect(find.byKey(const ValueKey('drag_out_async')), findsOneWidget);
  });
}
