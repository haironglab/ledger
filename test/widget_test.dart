import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_app/data/dao/ledger_repository.dart';
import 'package:ledger_app/data/db/app_database.dart';
import 'package:ledger_app/main.dart';
import 'package:ledger_app/models/transaction.dart';
import 'package:ledger_app/utils/date_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'helpers/test_db.dart';

void main() {
  setUpAll(initTestDatabase);
  setUp(setUpTestDatabase);
  tearDown(tearDownTestDatabase);

  final repo = LedgerRepository.instance;
  const emptyList = '本月暂无账单，点击右下角 + 记一笔';
  final row = find.widgetWithText(ListTile, '餐饮');
  final confirm = find.widgetWithText(FilledButton, '删除');

  Future<int> seedExpense() async {
    final category = (await repo.categoriesOfType('expense')).first;
    final now = DateTime.now();
    return repo.insertTransaction(
      TransactionRecord(
        id: 0,
        type: 'expense',
        amountCents: 12345,
        categoryId: category.id,
        occurredAt: DateUtil.format(now),
        note: '',
        createdAt: now.millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    // 预留真实事件循环给 SQLite，同时推进 Widget 测试的动画时钟。
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await tester.pump(const Duration(milliseconds: 50));
      if (!tester.binding.hasScheduledFrame) return;
    }
    fail('Ledger UI did not settle');
  }

  void ledgerWidgetTest(String name, Future<void> Function(WidgetTester) test) {
    testWidgets(name, (tester) async {
      await tester.runAsync(() => test(tester));
    });
  }

  Future<void> showApp(WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await settle(tester);
  }

  Future<void> swipe(WidgetTester tester) async {
    await tester.drag(row, const Offset(-640, 0));
    await settle(tester);
    expect(find.text('删除账单'), findsOneWidget);
  }

  Future<void> openStats(WidgetTester tester) async {
    await tester.tap(find.text('统计'));
    await settle(tester);
  }

  ledgerWidgetTest('renders the empty ledger home', (tester) async {
    await showApp(tester);
    expect(find.text('明细'), findsNWidgets(2));
    expect(find.text(emptyList), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  ledgerWidgetTest('startup can retry a failed database open', (tester) async {
    final path = await getDatabasesPath();
    final blocker = await File('$path/blocker').create();
    await databaseFactory.setDatabasesPath(blocker.path);
    await showApp(tester);

    expect(find.text('无法打开本地账本，请重试。'), findsOneWidget);
    expect(find.text(emptyList), findsNothing);
    await databaseFactory.setDatabasesPath(path);
    await tester.tap(find.text('重试'));
    await settle(tester);
    expect(find.text(emptyList), findsOneWidget);
  });

  ledgerWidgetTest('query failures are not shown as an empty ledger', (
    tester,
  ) async {
    await seedExpense();
    final db = await AppDatabase.instance.database;
    await db.execute('ALTER TABLE transactions RENAME TO hidden_transactions');
    await showApp(tester);

    expect(find.text('无法读取账单，请重试。'), findsOneWidget);
    expect(find.text(emptyList), findsNothing);
    await openStats(tester);
    expect(find.text('无法读取统计，请重试。'), findsOneWidget);

    await db.execute('ALTER TABLE hidden_transactions RENAME TO transactions');
    await tester.tap(find.text('重试'));
    await settle(tester);
    expect(find.text('100.0% · 1 笔'), findsOneWidget);
    await tester.tap(find.text('明细'));
    await settle(tester);
    await tester.tap(find.text('重试'));
    await settle(tester);
    expect(row, findsOneWidget);
  });

  ledgerWidgetTest('swipe deletes after one confirmation and refreshes stats', (
    tester,
  ) async {
    final id = await seedExpense();
    await showApp(tester);
    await swipe(tester);
    await tester.tap(confirm);
    await settle(tester);

    expect(find.text('删除账单'), findsNothing);
    expect(find.text(emptyList), findsOneWidget);
    expect(await repo.transactionById(id), isNull);
    await openStats(tester);
    expect(find.text('本月暂无支出数据'), findsOneWidget);
    expect(find.text('100.0% · 1 笔'), findsNothing);
  });

  ledgerWidgetTest('cancelling swipe keeps the ledger entry', (tester) async {
    final id = await seedExpense();
    await showApp(tester);
    await swipe(tester);
    await tester.tap(find.text('取消'));
    await settle(tester);

    expect(row, findsOneWidget);
    expect(await repo.transactionById(id), isNotNull);
  });

  ledgerWidgetTest(
    'a failed swipe deletion keeps the entry and shows an error',
    (tester) async {
      final id = await seedExpense();
      final db = await AppDatabase.instance.database;
      await db.execute('''
      CREATE TRIGGER fail_delete BEFORE DELETE ON transactions
      BEGIN SELECT RAISE(ABORT, 'delete failed'); END;
    ''');
      await showApp(tester);
      await swipe(tester);
      await tester.tap(confirm);
      await settle(tester);

      expect(find.text('删除失败，账单未移除，请重试'), findsOneWidget);
      expect(row, findsOneWidget);
      expect(await repo.transactionById(id), isNotNull);
    },
  );

  ledgerWidgetTest('long-press deletion also refreshes stats', (tester) async {
    await seedExpense();
    await showApp(tester);
    final gesture = await tester.startGesture(tester.getCenter(row));
    await Future<void>.delayed(const Duration(milliseconds: 550));
    await gesture.up();
    await settle(tester);
    await tester.tap(confirm);
    await settle(tester);

    expect(find.text(emptyList), findsOneWidget);
    await openStats(tester);
    expect(find.text('本月暂无支出数据'), findsOneWidget);
  });

  ledgerWidgetTest('editing across a month boundary refreshes both tabs', (
    tester,
  ) async {
    await seedExpense();
    await showApp(tester);
    await tester.tap(row);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('日期'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('日期'));
    await settle(tester);

    final dialog = find.byType(DatePickerDialog);
    final strings = MaterialLocalizations.of(tester.element(dialog));
    await tester.tap(find.byTooltip(strings.previousMonthTooltip));
    await settle(tester);
    await tester.tap(find.descendant(of: dialog, matching: find.text('15')));
    await tester.tap(find.widgetWithText(TextButton, strings.okButtonLabel));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await settle(tester);

    expect(find.text(emptyList), findsOneWidget);
    await openStats(tester);
    expect(find.text('本月暂无支出数据'), findsOneWidget);
    await tester.tap(find.byTooltip('上个月'));
    await settle(tester);
    expect(find.text('100.0% · 1 笔'), findsOneWidget);
    await tester.tap(find.text('明细'));
    await settle(tester);
    expect(row, findsOneWidget);
  });
}
