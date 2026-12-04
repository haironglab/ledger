import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_app/data/dao/ledger_repository.dart';
import 'package:ledger_app/data/db/app_database.dart';
import 'package:ledger_app/models/category.dart';
import 'package:ledger_app/models/transaction.dart';

import 'helpers/test_db.dart';

void main() {
  setUpAll(initTestDatabase);
  setUp(setUpTestDatabase);
  tearDown(tearDownTestDatabase);

  final repo = LedgerRepository.instance;

  test('categories seed has 13 items', () async {
    final expense = await repo.categoriesOfType('expense');
    final income = await repo.categoriesOfType('income');
    expect(expense.length, 8);
    expect(income.length, 5);
  });

  test('insert + query + summary + aggregates round trip', () async {
    final cats = await repo.categoriesOfType('expense');
    final category = cats.first;

    final now = DateTime(2026, 11, 26);
    final id = await repo.insertTransaction(
      TransactionRecord(
        id: 0,
        type: 'expense',
        amountCents: 1250,
        categoryId: category.id,
        occurredAt: '2026-11-26',
        note: '测试',
        createdAt: now.millisecondsSinceEpoch,
      ),
    );
    expect(id, greaterThan(0));

    final list = await repo.queryTransactions(year: 2026, month: 11);
    expect(list.length, 1);
    expect(list.first.transaction.amountCents, 1250);
    expect(list.first.category.name, category.name);

    final summary = await repo.monthlySummary(2026, 11);
    expect(summary.expenseCents, 1250);
    expect(summary.incomeCents, 0);
    expect(summary.balanceCents, -1250);
    expect(summary.count, 1);

    final aggregates = await repo.categoryAggregates(
      year: 2026,
      month: 11,
      type: 'expense',
    );
    expect(aggregates.length, 1);
    expect(aggregates.first.totalCents, 1250);
    expect(aggregates.first.count, 1);
  });

  test(
    'reopened database preserves records and applies combined filters',
    () async {
      final expenses = await repo.categoriesOfType('expense');
      final income = (await repo.categoriesOfType('income')).first;
      Future<int> insert(Category category, String date) =>
          repo.insertTransaction(
            TransactionRecord(
              id: 0,
              type: category.type,
              amountCents: 250,
              categoryId: category.id,
              occurredAt: date,
              note: '',
              createdAt: 1,
            ),
          );

      final target = await insert(expenses.first, '2026-11-30');
      await insert(expenses[1], '2026-11-30');
      await insert(expenses.first, '2026-12-01');
      await insert(income, '2026-11-30');
      await AppDatabase.instance.close();

      final rows = await repo.queryTransactions(
        year: 2026,
        month: 11,
        type: 'expense',
        categoryId: expenses.first.id,
      );
      expect(rows.map((row) => row.transaction.id), [target]);
      final summary = await repo.monthlySummary(2026, 11);
      expect(summary.expenseCents, 500);
      expect(summary.incomeCents, 250);
      expect(summary.count, 3);
    },
  );
}
