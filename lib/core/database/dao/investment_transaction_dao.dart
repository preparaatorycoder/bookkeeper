import 'package:bookkeeper/models/investment_transaction.dart';
import 'package:bookkeeper/core/database/database_helper.dart';

/// 投资交易明细数据访问对象
class InvestmentTransactionDao {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// 获取指定投资的所有交易记录
  Future<List<InvestmentTransaction>> getByInvestmentId(int investmentId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'investment_transactions',
      where: 'investment_id = ?',
      whereArgs: [investmentId],
      orderBy: 'transaction_date DESC',
    );
    return maps.map((m) => InvestmentTransaction.fromMap(m)).toList();
  }

  /// 插入交易记录
  Future<int> insert(InvestmentTransaction transaction) async {
    final db = await _dbHelper.database;
    return await db.insert('investment_transactions', transaction.toMap());
  }

  /// 更新交易记录
  Future<int> update(InvestmentTransaction transaction) async {
    final db = await _dbHelper.database;
    return await db.update(
      'investment_transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// 删除交易记录
  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'investment_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 获取指定投资的交易统计
  Future<Map<String, int>> getInvestmentStats(int investmentId) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type IN (0, 3) THEN amount ELSE 0 END), 0) as total_buy,
        COALESCE(SUM(CASE WHEN type IN (1, 4) THEN amount ELSE 0 END), 0) as total_sell,
        COALESCE(SUM(CASE WHEN type = 2 THEN amount ELSE 0 END), 0) as total_dividend,
        COALESCE(SUM(fee), 0) as total_fee
      FROM investment_transactions
      WHERE investment_id = ?
    ''', [investmentId]);

    if (result.isEmpty) {
      return {
        'total_buy': 0,
        'total_sell': 0,
        'total_dividend': 0,
        'total_fee': 0,
      };
    }

    return {
      'total_buy': result.first['total_buy'] as int,
      'total_sell': result.first['total_sell'] as int,
      'total_dividend': result.first['total_dividend'] as int,
      'total_fee': result.first['total_fee'] as int,
    };
  }
}