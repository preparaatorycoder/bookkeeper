import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
/// 负责SQLite数据库的初始化、建表、迁移
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const int _version = 2;
  static const String _dbName = 'bookkeeper.db';

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 按顺序建表（外键依赖）
    await db.execute(_createCategoriesTable);
    await db.execute(_createTransactionsTable);
    await db.execute(_createBudgetsTable);
    await db.execute(_createInvestmentsTable);
    await db.execute(_createInvestmentTransactionsTable);
    await db.execute(_createGoldAssetsTable);

    // 创建索引
    await db.execute(_createTransactionsDateIndex);
    await db.execute(_createTransactionsCategoryIndex);
    await db.execute(_createTransactionsTypeDateIndex);
    await db.execute(_createInvTransDateIndex);
    await db.execute(_createInvTransInvestmentIndex);

    // 插入默认分类
    await _insertDefaultCategories(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (int v = oldVersion + 1; v <= newVersion; v++) {
      switch (v) {
        case 2:
          await _migrateToV2(db);
          break;
        default:
          break;
      }
    }
  }

  // ==================== DDL ====================

  static const String _createCategoriesTable = '''
    CREATE TABLE categories (
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      name        TEXT NOT NULL,
      icon_code   TEXT NOT NULL,
      color       INTEGER NOT NULL,
      type        INTEGER NOT NULL,
      sort_order  INTEGER NOT NULL DEFAULT 0,
      is_default  INTEGER NOT NULL DEFAULT 0,
      is_active   INTEGER NOT NULL DEFAULT 1,
      created_at  INTEGER NOT NULL,
      updated_at  INTEGER NOT NULL,
      UNIQUE(name, type)
    );
  ''';

  static const String _createTransactionsTable = '''
    CREATE TABLE transactions (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      amount          INTEGER NOT NULL,
      type            INTEGER NOT NULL,
      category_id     INTEGER NOT NULL,
      note            TEXT DEFAULT '',
      transaction_date INTEGER NOT NULL,
      created_at      INTEGER NOT NULL,
      updated_at      INTEGER NOT NULL,
      is_deleted      INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (category_id) REFERENCES categories(id)
    );
  ''';

  static const String _createBudgetsTable = '''
    CREATE TABLE budgets (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      category_id     INTEGER NOT NULL,
      amount          INTEGER NOT NULL,
      month           TEXT NOT NULL,
      is_recurring    INTEGER NOT NULL DEFAULT 0,
      created_at      INTEGER NOT NULL,
      updated_at      INTEGER NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories(id),
      UNIQUE(category_id, month)
    );
  ''';

  static const String _createInvestmentsTable = '''
    CREATE TABLE investments (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      name            TEXT NOT NULL,
      code            TEXT DEFAULT '',
      type            INTEGER NOT NULL,
      status          INTEGER NOT NULL DEFAULT 0,
      total_cost      INTEGER NOT NULL DEFAULT 0,
      total_amount    INTEGER NOT NULL DEFAULT 0,
      current_value   INTEGER NOT NULL DEFAULT 0,
      annual_rate     INTEGER DEFAULT 0,
      maturity_date   INTEGER DEFAULT 0,
      created_at      INTEGER NOT NULL,
      updated_at      INTEGER NOT NULL,
      UNIQUE(code, type)
    );
  ''';

  static const String _createInvestmentTransactionsTable = '''
    CREATE TABLE investment_transactions (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      investment_id   INTEGER NOT NULL,
      type            INTEGER NOT NULL,
      amount          INTEGER NOT NULL,
      price           INTEGER NOT NULL,
      quantity        INTEGER NOT NULL,
      fee             INTEGER NOT NULL DEFAULT 0,
      note            TEXT DEFAULT '',
      transaction_date INTEGER NOT NULL,
      created_at      INTEGER NOT NULL,
      updated_at      INTEGER NOT NULL,
      FOREIGN KEY (investment_id) REFERENCES investments(id)
    );
  ''';

  static const String _createGoldAssetsTable = '''
    CREATE TABLE gold_assets (
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      name        TEXT NOT NULL,
      weight      INTEGER NOT NULL,
      buy_price   INTEGER NOT NULL,
      buy_date    INTEGER NOT NULL,
      note        TEXT DEFAULT '',
      created_at  INTEGER NOT NULL,
      updated_at  INTEGER NOT NULL
    );
  ''';

  // 索引
  static const String _createTransactionsDateIndex =
      'CREATE INDEX idx_transactions_date ON transactions(transaction_date);';
  static const String _createTransactionsCategoryIndex =
      'CREATE INDEX idx_transactions_category ON transactions(category_id, transaction_date);';
  static const String _createTransactionsTypeDateIndex =
      'CREATE INDEX idx_transactions_type_date ON transactions(type, transaction_date);';
  static const String _createInvTransInvestmentIndex =
      'CREATE INDEX idx_inv_trans_investment ON investment_transactions(investment_id);';
  static const String _createInvTransDateIndex =
      'CREATE INDEX idx_inv_trans_date ON investment_transactions(transaction_date);';

  // ==================== 迁移 ====================

  Future<void> _migrateToV2(Database db) async {
    await db.execute(_createGoldAssetsTable);
  }

  // ==================== 默认分类 ====================

  Future<void> _insertDefaultCategories(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // 支出分类
    final expenseCategories = [
      {'name': '餐饮', 'icon_code': 'restaurant', 'color': 0xFFFF6B6B, 'sort_order': 0},
      {'name': '交通', 'icon_code': 'directions_car', 'color': 0xFF4ECDC4, 'sort_order': 1},
      {'name': '购物', 'icon_code': 'shopping_bag', 'color': 0xFFFFE66D, 'sort_order': 2},
      {'name': '住房', 'icon_code': 'home', 'color': 0xFFA8E6CF, 'sort_order': 3},
      {'name': '娱乐', 'icon_code': 'sports_esports', 'color': 0xFFDDA0DD, 'sort_order': 4},
      {'name': '医疗', 'icon_code': 'local_hospital', 'color': 0xFFFF8A80, 'sort_order': 5},
      {'name': '教育', 'icon_code': 'school', 'color': 0xFF82B1FF, 'sort_order': 6},
      {'name': '通讯', 'icon_code': 'phone_android', 'color': 0xFFB388FF, 'sort_order': 7},
      {'name': '服饰', 'icon_code': 'checkroom', 'color': 0xFFFF80AB, 'sort_order': 8},
      {'name': '日用', 'icon_code': 'widgets', 'color': 0xFFCCBC90, 'sort_order': 9},
    ];

    // 收入分类
    final incomeCategories = [
      {'name': '工资', 'icon_code': 'account_balance', 'color': 0xFF4CAF50, 'sort_order': 0},
      {'name': '奖金', 'icon_code': 'card_giftcard', 'color': 0xFF8BC34A, 'sort_order': 1},
      {'name': '理财收入', 'icon_code': 'trending_up', 'color': 0xFF00BCD4, 'sort_order': 2},
      {'name': '兼职', 'icon_code': 'work', 'color': 0xFFFF9800, 'sort_order': 3},
      {'name': '其他收入', 'icon_code': 'more_horiz', 'color': 0xFF9E9E9E, 'sort_order': 4},
    ];

    final batch = db.batch();

    for (final cat in expenseCategories) {
      batch.insert('categories', {
        'name': cat['name'],
        'icon_code': cat['icon_code'],
        'color': cat['color'],
        'type': 0, // 支出
        'sort_order': cat['sort_order'],
        'is_default': 1,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }

    for (final cat in incomeCategories) {
      batch.insert('categories', {
        'name': cat['name'],
        'icon_code': cat['icon_code'],
        'color': cat['color'],
        'type': 1, // 收入
        'sort_order': cat['sort_order'],
        'is_default': 1,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }

    await batch.commit(noResult: true);
  }
}