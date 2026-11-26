import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ledger_app/main.dart';

void main() {
  testWidgets('MyApp renders ledger home smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // 主界面标题「明细」与空状态引导文案应正常渲染。
    expect(find.text('明细'), findsOneWidget);
    expect(find.text('本月暂无账单，点击右下角 + 记一笔'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
