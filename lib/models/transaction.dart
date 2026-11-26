import 'category.dart';

/// 账单实体，对应 `transactions` 表。
class TransactionRecord {
  final int id;

  /// `expense`（支出）或 `income`（收入）。
  final String type;

  /// 金额，单位「分」。
  final int amountCents;
  final int categoryId;

  /// 账单发生日期，本地日期字符串 `YYYY-MM-DD`。
  final String occurredAt;
  final String note;

  /// 创建时间戳（毫秒），用于同日排序。
  final int createdAt;

  const TransactionRecord({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.categoryId,
    required this.occurredAt,
    required this.note,
    required this.createdAt,
  });

  factory TransactionRecord.fromMap(Map<String, Object?> map) {
    return TransactionRecord(
      id: map['id'] as int,
      type: map['type'] as String,
      amountCents: map['amount_cents'] as int,
      categoryId: map['category_id'] as int,
      occurredAt: map['occurred_at'] as String,
      note: map['note'] as String,
      createdAt: map['created_at'] as int,
    );
  }

  /// 不带 `id` 的新增记录（由数据库自增生成）。
  Map<String, Object?> toInsertMap() {
    return {
      'type': type,
      'amount_cents': amountCents,
      'category_id': categoryId,
      'occurred_at': occurredAt,
      'note': note,
      'created_at': createdAt,
    };
  }

  Map<String, Object?> toUpdateMap() {
    return {
      'type': type,
      'amount_cents': amountCents,
      'category_id': categoryId,
      'occurred_at': occurredAt,
      'note': note,
      'created_at': createdAt,
    };
  }
}

/// 账单 + 所属分类的展示信息（由 JOIN 查询返回）。
class TransactionWithCategory {
  final TransactionRecord transaction;
  final Category category;

  const TransactionWithCategory({
    required this.transaction,
    required this.category,
  });

  factory TransactionWithCategory.fromMap(Map<String, Object?> map) {
    return TransactionWithCategory(
      transaction: TransactionRecord(
        id: map['id'] as int,
        type: map['type'] as String,
        amountCents: map['amount_cents'] as int,
        categoryId: map['category_id'] as int,
        occurredAt: map['occurred_at'] as String,
        note: map['note'] as String,
        createdAt: map['created_at'] as int,
      ),
      category: Category(
        id: map['category_id'] as int,
        name: map['category_name'] as String,
        type: map['type'] as String,
        icon: map['category_icon'] as String,
        color: map['category_color'] as int,
        sortOrder: map['category_sort_order'] as int,
      ),
    );
  }
}
