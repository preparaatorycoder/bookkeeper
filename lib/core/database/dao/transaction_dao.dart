import 'package:bookkeeper/models/transaction.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/core/database/database_helper.dart';

/// 交易记录数据访问对象
class TransactionDao {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// 按月查询交易列表（带分类信息）
  Future<List<Transaction>> getByMonth(int year, int month) async {
    final db = await _dbHelper.database;
    final startDate = DateTime(year, month, 1).millisecondsSinceEpoch;
    final endDate = DateTime(year, month + 1, 1).millisecondsSinceEpoch;

    final maps = await db.rawQuery('''
      SELECT t.*,
        c.name as category_name,
        c.icon_code as category_icon_code,
        c.color as category_color,
        c.type as category_type,
        c.sort_order as category_sort_order,
        c.is_default as category_is_default,
        c.is_active as category_is_active,
        c.created_at as category_created_at,
        c.updated_at as category_updated_at
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.transaction_date >= ? AND t.transaction_date < ?
        AND t.is_deleted = 0
      ORDER BY t.transaction_date DESC, t.created_at DESC
    ''', [startDate, endDate]);

    return maps.map((m) => Transaction.fromMapWithCategory(m)).toList();
  }

  /// 获取今日交易
  Future<List<Transaction>> getToday() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT t.*,
        c.name as category_name,
        c.icon_code as category_icon_code,
        c.color as category_color,
        c.type as category_type,
        c.sort_order as category_sort_order,
        c.is_default as category_is_default,
        c.is_active as category_is_active,
        c.created_at as category_created_at,
        c.updated_at as category_updated_at
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.transaction_date >= ? AND t.transaction_date < ?
        AND t.is_deleted = 0
      ORDER BY t.transaction_date DESC, t.created_at DESC
    ''', [today.millisecondsSinceEpoch, tomorrow.millisecondsSinceEpoch]);

    return maps.map((m) => Transaction.fromMapWithCategory(m)).toList();
  }

  /// 插入交易记录
  Future<int> insert(Transaction transaction) async {
    final db = await _dbHelper.database;
    return await db.insert('transactions', transaction.toMap());
  }

  /// 更新交易记录
  Future<int> update(Transaction transaction) async {
    final db = await _dbHelper.database;
    return await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// 软删除交易记录
  Future<int> softDelete(int id) async {
    final db = await _dbHelper.database;
    return await db.update(
      'transactions',
      {
        'is_deleted': 1,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 今日收支摘要
  /// 返回今日支出总额、收入总额和交易笔数
  Future<Map<String, dynamic>> getTodaySummary() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) as total_expense,
        COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) as total_income,
        COUNT(*) as count
      FROM transactions
      WHERE transaction_date >= ? AND transaction_date < ?
        AND is_deleted = 0
    ''', [
      TransactionType.expense.value,
      TransactionType.income.value,
      today.millisecondsSinceEpoch,
      tomorrow.millisecondsSinceEpoch,
    ]);

    return result.first;
  }

  /// 当月支出总额
  Future<int> getMonthlyExpenseTotal(int year, int month) async {
    final db = await _dbHelper.database;
    final startDate = DateTime(year, month, 1).millisecondsSinceEpoch;
    final endDate = DateTime(year, month + 1, 1).millisecondsSinceEpoch;

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE type = ? AND transaction_date >= ? AND transaction_date < ?
        AND is_deleted = 0
    ''', [TransactionType.expense.value, startDate, endDate]);

    return result.first['total'] as int;
  }

  /// 当月收入总额
  Future<int> getMonthlyIncomeTotal(int year, int month) async {
    final db = await _dbHelper.database;
    final startDate = DateTime(year, month, 1).millisecondsSinceEpoch;
    final endDate = DateTime(year, month + 1, 1).millisecondsSinceEpoch;

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE type = ? AND transaction_date >= ? AND transaction_date < ?
        AND is_deleted = 0
    ''', [TransactionType.income.value, startDate, endDate]);

    return result.first['total'] as int;
  }

  /// 当月分类统计（支出）
  Future<List<Map<String, dynamic>>> getMonthlyCategoryStats(
    int year,
    int month, {
    TransactionType type = TransactionType.expense,
  }) async {
    final db = await _dbHelper.database;
    final startDate = DateTime(year, month, 1).millisecondsSinceEpoch;
    final endDate = DateTime(year, month + 1, 1).millisecondsSinceEpoch;

    return db.rawQuery('''
      SELECT c.id, c.name, c.icon_code, c.color, c.type,
        SUM(t.amount) as total_amount,
        COUNT(*) as count
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.type = ? AND t.transaction_date >= ? AND t.transaction_date < ?
        AND t.is_deleted = 0
      GROUP BY c.id
      ORDER BY total_amount DESC
    ''', [type.value, startDate, endDate]);
  }
}