import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bookkeeper/core/database/database_helper.dart';
import 'package:bookkeeper/core/database/dao/category_dao.dart';
import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';

/// 分类DAO Provider
final categoryDaoProvider = Provider<CategoryDao>((ref) {
  return CategoryDao();
});

/// 所有活跃分类 Provider
final categoriesProvider =
    AsyncNotifierProvider<CategoriesNotifier, List<Category>>(
  CategoriesNotifier.new,
);

/// 按类型获取分类 Provider
final expenseCategoriesProvider = Provider<AsyncValue<List<Category>>>((ref) {
  final asyncCategories = ref.watch(categoriesProvider);
  return asyncCategories.when(
    data: (categories) =>
        AsyncValue.data(categories.where((c) => c.type == CategoryType.expense).toList()),
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

final incomeCategoriesProvider = Provider<AsyncValue<List<Category>>>((ref) {
  final asyncCategories = ref.watch(categoriesProvider);
  return asyncCategories.when(
    data: (categories) =>
        AsyncValue.data(categories.where((c) => c.type == CategoryType.income).toList()),
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

/// 分类状态管理
class CategoriesNotifier extends AsyncNotifier<List<Category>> {
  @override
  Future<List<Category>> build() async {
    final dao = ref.read(categoryDaoProvider);
    return dao.getAll();
  }

  /// 添加自定义分类
  Future<int> addCategory(Category category) async {
    final dao = ref.read(categoryDaoProvider);
    final id = await dao.insert(category);
    // 刷新列表
    ref.invalidateSelf();
    return id;
  }

  /// 更新分类
  Future<void> updateCategory(Category category) async {
    final dao = ref.read(categoryDaoProvider);
    await dao.update(category);
    ref.invalidateSelf();
  }

  /// 删除分类（软删除）
  Future<void> deleteCategory(int id) async {
    final dao = ref.read(categoryDaoProvider);
    await dao.deactivate(id);
    ref.invalidateSelf();
  }

  /// 批量更新分类排序（拖拽排序后调用）
  ///
  /// 将传入的 [reordered] 列表按索引顺序写入 sort_order 字段，
  /// 重新查询时自动按新顺序排列。
  Future<void> reorderCategories(List<Category> reordered) async {
    final dao = ref.read(categoryDaoProvider);
    final now = DateTime.now();
    for (int i = 0; i < reordered.length; i++) {
      final cat = reordered[i].copyWith(sortOrder: i, updatedAt: now);
      await dao.update(cat);
    }
    ref.invalidateSelf();
  }
}