import 'package:bookkeeper/models/gold_asset.dart';
import 'package:bookkeeper/core/database/database_helper.dart';

class GoldAssetDao {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<GoldAsset>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'gold_assets',
      orderBy: 'buy_date DESC',
    );
    return maps.map((m) => GoldAsset.fromMap(m)).toList();
  }

  Future<GoldAsset?> getById(int id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'gold_assets',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return GoldAsset.fromMap(maps.first);
  }

  Future<int> insert(GoldAsset asset) async {
    final db = await _dbHelper.database;
    return await db.insert('gold_assets', asset.toMap());
  }

  Future<int> update(GoldAsset asset) async {
    final db = await _dbHelper.database;
    return await db.update(
      'gold_assets',
      asset.toMap(),
      where: 'id = ?',
      whereArgs: [asset.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'gold_assets',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
