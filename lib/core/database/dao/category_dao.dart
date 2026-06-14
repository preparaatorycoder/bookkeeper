import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/core/database/database_helper.dart';

/// 分类数据访问对象
class CategoryDao {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Category>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'categories',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'type ASC, sort_order ASC',
    );
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<List<Category>> getByType(CategoryType type) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'categories',
      where: 'type = ? AND is_active = ?',
      whereArgs: [type.value, 1],
      orderBy: 'sort_order ASC',
    );
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<Category?> getById(int id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Category.fromMap(maps.first);
  }

  Future<int> insert(Category category) async {
    final db = await _dbHelper.database;
    return await db.insert('categories', category.toMap());
  }

  Future<int> update(Category category) async {
    final db = await _dbHelper.database;
    return await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  /// 软删除（设为不活跃）
  Future<int> deactivate(int id) async {
    final db = await _dbHelper.database;
    return await db.update(
      'categories',
      {'is_active': 0, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 获取下一个排序号
  Future<int> getNextSortOrder(CategoryType type) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT MAX(sort_order) as max_sort FROM categories WHERE type = ?',
      [type.value],
    );
    final maxSort = result.first['max_sort'] as int? ?? -1;
    return maxSort + 1;
  }
}