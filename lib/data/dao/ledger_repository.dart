import 'package:sqflite/sqflite.dart';

import '../../models/category.dart';
import '../../models/summary.dart';
import '../../models/transaction.dart';
import '../../utils/date_util.dart';
import '../db/app_database.dart';

/// 账单与分类的数据访问层（Repository）。
///
/// 所有查询均使用参数化 SQL，避免拼接注入；月份按 `YYYY-MM-%` 前缀过滤，
/// 保证本地日期归属正确。
class LedgerRepository {
  LedgerRepository._internal();
  static final LedgerRepository instance = LedgerRepository._internal();

  Future<Database> get _db => AppDatabase.instance.database;

  /// 获取某类型（expense/income）下的所有分类，按 sort_order 升序。
  Future<List<Category>> categoriesOfType(String type) async {
    final db = await _db;
    final rows = await db.query(
      'categories',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'sort_order',
    );
    return rows.map(Category.fromMap).toList();
  }

  Future<Category?> categoryById(int id) async {
    final db = await _db;
    final rows = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Category.fromMap(rows.first);
  }

  Future<TransactionRecord?> transactionById(int id) async {
    final db = await _db;
    final rows = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : TransactionRecord.fromMap(rows.first);
  }

  Future<int> insertTransaction(TransactionRecord record) async {
    final db = await _db;
    return db.insert('transactions', record.toInsertMap());
  }

  Future<int> updateTransaction(TransactionRecord record) async {
    final db = await _db;
    return db.update(
      'transactions',
      record.toUpdateMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await _db;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// 查询某月账单（可叠加类型、分类筛选），按日期与创建时间倒序。
  Future<List<TransactionWithCategory>> queryTransactions({
    required int year,
    required int month,
    String? type,
    int? categoryId,
  }) async {
    final db = await _db;

    final where = StringBuffer('t.occurred_at LIKE ?');
    final args = <Object>[DateUtil.monthPrefix(year, month)];
    if (type != null) {
      where.write(' AND t.type = ?');
      args.add(type);
    }
    if (categoryId != null) {
      where.write(' AND t.category_id = ?');
      args.add(categoryId);
    }

    final rows = await db.rawQuery('''
      SELECT
        t.id, t.type, t.amount_cents, t.category_id, t.occurred_at,
        t.note, t.created_at,
        c.name AS category_name, c.icon AS category_icon,
        c.color AS category_color, c.sort_order AS category_sort_order
      FROM transactions t
      JOIN categories c ON c.id = t.category_id
      WHERE $where
      ORDER BY t.occurred_at DESC, t.created_at DESC
    ''', args);

    return rows.map(TransactionWithCategory.fromMap).toList();
  }

  /// 月度收支汇总（总支出、总收入、总笔数）。
  Future<MonthlySummary> monthlySummary(int year, int month) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT type, SUM(amount_cents) AS total, COUNT(*) AS cnt
      FROM transactions
      WHERE occurred_at LIKE ?
      GROUP BY type
    ''',
      [DateUtil.monthPrefix(year, month)],
    );

    var expense = 0;
    var income = 0;
    var count = 0;
    for (final row in rows) {
      final total = (row['total'] as int?) ?? 0;
      final cnt = (row['cnt'] as int?) ?? 0;
      count += cnt;
      if (row['type'] == 'expense') {
        expense = total;
      } else {
        income = total;
      }
    }
    return MonthlySummary(
      expenseCents: expense,
      incomeCents: income,
      count: count,
    );
  }

  /// 某月某类型下各分类的聚合结果，按金额从高到低排序。
  Future<List<CategoryAggregate>> categoryAggregates({
    required int year,
    required int month,
    required String type,
  }) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT
        c.id, c.name, c.type, c.icon, c.color, c.sort_order,
        SUM(t.amount_cents) AS total_cents, COUNT(*) AS cnt
      FROM transactions t
      JOIN categories c ON c.id = t.category_id
      WHERE t.occurred_at LIKE ? AND t.type = ?
      GROUP BY t.category_id
      ORDER BY total_cents DESC
    ''',
      [DateUtil.monthPrefix(year, month), type],
    );

    return rows.map((row) {
      return CategoryAggregate(
        category: Category(
          id: row['id'] as int,
          name: row['name'] as String,
          type: row['type'] as String,
          icon: row['icon'] as String,
          color: row['color'] as int,
          sortOrder: row['sort_order'] as int,
        ),
        totalCents: (row['total_cents'] as int?) ?? 0,
        count: (row['cnt'] as int?) ?? 0,
      );
    }).toList();
  }
}
