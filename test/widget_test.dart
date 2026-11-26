import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ledger_app/main.dart';

import 'helpers/test_db.dart';

void main() {
  setUpAll(initTestDatabase);
  setUp(resetTestDatabase);
  tearDown(resetTestDatabase);

  testWidgets('MyApp renders ledger home smoke test', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const MyApp());
      // 等待数据库初始化、分类加载与账单查询完成。
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await tester.pump();
    });

    // AppBar 标题 + 底部导航标签各有一个「明细」。
    expect(find.text('明细'), findsNWidgets(2));
    expect(find.text('本月暂无账单，点击右下角 + 记一笔'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
