import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  static const String _dbName = 'ledger.db';
  static const int _dbVersion = 1;

  Future<Database>? _dbFuture;

  /// 获取全局唯一 Database 实例（防止并发重复初始化）
  Future<Database> get database => _dbFuture ??= _openDatabase();

  Future<Database> _openDatabase() async {
    try {
      return await _initDatabase();
    } catch (_) {
      _dbFuture = null;
      rethrow;
    }
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = join(dbDir, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// 每次打开数据库连接时执行：开启外键约束
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// 仅在数据库首次创建时执行：建表、建索引、写入默认分类种子数据
  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    // 1. 分类表
    batch.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('expense', 'income')),
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        UNIQUE (name, type)
      )
    ''');

    // 2. 账单表
    batch.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK (type IN ('expense', 'income')),
        amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
        category_id INTEGER NOT NULL,
        occurred_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
      )
    ''');

    // 3. 索引
    batch.execute('''
      CREATE INDEX idx_categories_type_sort
      ON categories (type, sort_order)
    ''');
    batch.execute('''
      CREATE INDEX idx_transactions_occurred_created
      ON transactions (occurred_at DESC, created_at DESC)
    ''');
    batch.execute('''
      CREATE INDEX idx_transactions_type_occurred
      ON transactions (type, occurred_at)
    ''');
    batch.execute('''
      CREATE INDEX idx_transactions_category_occurred
      ON transactions (category_id, occurred_at)
    ''');

    // 4. 写入 MVP 13 项默认分类种子数据
    for (final category in _defaultCategories) {
      batch.insert('categories', category);
    }

    await batch.commit(noResult: true);
  }

  /// 版本迁移骨架：后续递增 _dbVersion 时按版本顺序增量执行 DDL
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 示例：未来 V2 新增预算表或给 transactions 加字段时这样写
    // if (oldVersion < 2) {
    //   await db.execute('ALTER TABLE transactions ADD COLUMN account_id INTEGER');
    // }
  }

  Future<void> close() async {
    if (_dbFuture != null) {
      final db = await _dbFuture!;
      await db.close();
      _dbFuture = null;
    }
  }

  static const List<Map<String, Object>> _defaultCategories = [
    {
      'name': '餐饮',
      'type': 'expense',
      'icon': 'restaurant',
      'color': 0xFFFF7043,
      'sort_order': 1,
    },
    {
      'name': '交通',
      'type': 'expense',
      'icon': 'directions_bus',
      'color': 0xFF42A5F5,
      'sort_order': 2,
    },
    {
      'name': '购物',
      'type': 'expense',
      'icon': 'shopping_bag',
      'color': 0xFFEC407A,
      'sort_order': 3,
    },
    {
      'name': '居住',
      'type': 'expense',
      'icon': 'home',
      'color': 0xFF8D6E63,
      'sort_order': 4,
    },
    {
      'name': '娱乐',
      'type': 'expense',
      'icon': 'sports_esports',
      'color': 0xFFAB47BC,
      'sort_order': 5,
    },
    {
      'name': '医疗',
      'type': 'expense',
      'icon': 'local_hospital',
      'color': 0xFFEF5350,
      'sort_order': 6,
    },
    {
      'name': '学习',
      'type': 'expense',
      'icon': 'menu_book',
      'color': 0xFF5C6BC0,
      'sort_order': 7,
    },
    {
      'name': '其他支出',
      'type': 'expense',
      'icon': 'more_horiz',
      'color': 0xFF78909C,
      'sort_order': 8,
    },
    {
      'name': '工资',
      'type': 'income',
      'icon': 'payments',
      'color': 0xFF26A69A,
      'sort_order': 1,
    },
    {
      'name': '兼职',
      'type': 'income',
      'icon': 'work',
      'color': 0xFF66BB6A,
      'sort_order': 2,
    },
    {
      'name': '理财',
      'type': 'income',
      'icon': 'trending_up',
      'color': 0xFFFFA726,
      'sort_order': 3,
    },
    {
      'name': '红包',
      'type': 'income',
      'icon': 'redeem',
      'color': 0xFFEF5350,
      'sort_order': 4,
    },
    {
      'name': '其他收入',
      'type': 'income',
      'icon': 'more_horiz',
      'color': 0xFF78909C,
      'sort_order': 5,
    },
  ];
}
