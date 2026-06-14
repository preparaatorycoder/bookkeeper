import 'package:bookkeeper/models/investment.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/core/database/database_helper.dart';

/// 投资产品数据访问对象
class InvestmentDao {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// 获取所有持有中的投资
  Future<List<Investment>> getAll({InvestmentStatus? status}) async {
    final db = await _dbHelper.database;
    final where = status != null
        ? 'WHERE status = ?'
        : '';
    final args = status != null ? [status.value] : <int>[];

    final maps = await db.rawQuery('''
      SELECT * FROM investments $where
      ORDER BY type ASC, updated_at DESC
    ''', args);

    return maps.map((m) => Investment.fromMap(m)).toList();
  }

  /// 按类型获取投资列表
  Future<List<Investment>> getByType(InvestmentType type) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'investments',
      where: 'type = ?',
      whereArgs: [type.value],
      orderBy: 'updated_at DESC',
    );
    return maps.map((m) => Investment.fromMap(m)).toList();
  }

  /// 获取单个投资
  Future<Investment?> getById(int id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'investments',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Investment.fromMap(maps.first);
  }

  /// 插入投资产品
  Future<int> insert(Investment investment) async {
    final db = await _dbHelper.database;
    return await db.insert('investments', investment.toMap());
  }

  /// 更新投资产品（含持仓汇总）
  Future<int> update(Investment investment) async {
    final db = await _dbHelper.database;
    return await db.update(
      'investments',
      investment.toMap(),
      where: 'id = ?',
      whereArgs: [investment.id],
    );
  }

  /// 删除投资产品
  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    // 同时删除关联的交易记录
    await db.delete(
      'investment_transactions',
      where: 'investment_id = ?',
      whereArgs: [id],
    );
    return await db.delete(
      'investments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}