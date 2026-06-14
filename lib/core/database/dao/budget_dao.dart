import 'package:bookkeeper/models/budget.dart';
import 'package:bookkeeper/core/database/database_helper.dart';

/// 预算数据访问对象
class BudgetDao {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// 获取指定月份的所有预算
  Future<List<Budget>> getByMonth(String month) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'budgets',
      where: 'month = ?',
      whereArgs: [month],
    );
    return maps.map((m) => Budget.fromMap(m)).toList();
  }

  /// 获取指定分类的当月预算
  Future<Budget?> getByCategoryAndMonth(int categoryId, String month) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'budgets',
      where: 'category_id = ? AND month = ?',
      whereArgs: [categoryId, month],
    );
    if (maps.isEmpty) return null;
    return Budget.fromMap(maps.first);
  }

  /// 插入预算
  Future<int> insert(Budget budget) async {
    final db = await _dbHelper.database;
    return await db.insert('budgets', budget.toMap());
  }

  /// 更新预算
  Future<int> update(Budget budget) async {
    final db = await _dbHelper.database;
    return await db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  /// 插入或更新预算（按 category_id + month 唯一约束）
  Future<int> upsert(Budget budget) async {
    final existing = await getByCategoryAndMonth(
      budget.categoryId,
      budget.month,
    );
    if (existing != null) {
      return update(budget.copyWith(id: existing.id));
    }
    return insert(budget);
  }

  /// 删除预算
  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'budgets',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}