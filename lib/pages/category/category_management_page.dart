import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/providers/category_provider.dart';
import 'package:bookkeeper/widgets/category/category_grid.dart';
import 'package:bookkeeper/widgets/common/common_widgets.dart';

/// 分类管理页面
///
/// 支持支出/收入 Tab 切换、拖拽排序、新增/编辑/删除分类。
/// 默认分类（isDefault == true）不可删除，只能编辑。
class CategoryManagementPage extends ConsumerStatefulWidget {
  const CategoryManagementPage({super.key});

  @override
  ConsumerState<CategoryManagementPage> createState() =>
      _CategoryManagementPageState();
}

class _CategoryManagementPageState
    extends ConsumerState<CategoryManagementPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  CategoryType _type = CategoryType.expense;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final newType = _tabController.index == 0
            ? CategoryType.expense
            : CategoryType.income;
        if (newType != _type) {
          setState(() => _type = newType);
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// 从全量分类中筛选当前类型并按 sortOrder 排序
  List<Category> _filterCurrent(List<Category> all) {
    final list = all.where((c) => c.type == _type).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  Future<void> _onReorder(List<Category> all, int oldIndex, int newIndex) async {
    // ReorderableListView 约定：当 newIndex > oldIndex 时需要 -1
    if (newIndex > oldIndex) newIndex -= 1;
    final list = _filterCurrent(all);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    HapticFeedback.lightImpact();
    await ref.read(categoriesProvider.notifier).reorderCategories(list);
  }

  void _showEditSheet({Category? category}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _CategoryEditSheet(
        type: _type,
        category: category,
      ),
    );
  }

  Future<void> _confirmDelete(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除分类'),
        content: Text('确定要删除「${category.name}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(categoriesProvider.notifier).deleteCategory(category.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncCategories = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('分类管理'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '支出'),
            Tab(text: '收入'),
          ],
        ),
      ),
      body: AsyncWidget<List<Category>>(
        value: asyncCategories,
        data: (all) {
          final list = _filterCurrent(all);
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.category_outlined,
              title: '暂无分类',
              subtitle: '点击下方按钮新增分类',
            );
          }
          return ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: list.length,
            onReorder: (oldIndex, newIndex) =>
                _onReorder(all, oldIndex, newIndex),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            proxyDecorator: (child, _, __) =>
                Material(elevation: 4, borderRadius: BorderRadius.circular(12), child: child),
            itemBuilder: (context, index) {
              final cat = list[index];
              return _CategoryTile(
                key: ValueKey(cat.id),
                category: cat,
                index: index,
                onTap: () => _showEditSheet(category: cat),
                onDelete: cat.isDefault
                    ? null
                    : () => _confirmDelete(cat),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEditSheet(),
        icon: const Icon(Icons.add),
        label: const Text('新增分类'),
      ),
    );
  }
}

/// 分类列表项
class _CategoryTile extends StatelessWidget {
  final Category category;
  final int index;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _CategoryTile({
    required this.category,
    required this.index,
    required this.onTap,
    this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CategoryIcon(
          iconCode: category.iconCode,
          color: category.color,
          size: 40,
        ),
        title: Text(category.name),
        subtitle: category.isDefault
            ? const Text(
                '默认分类',
                style: TextStyle(fontSize: 12, color: AppColors.textHint),
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: onDelete,
                tooltip: '删除',
                splashRadius: 18,
              ),
            // 拖拽手柄
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.drag_handle, color: AppColors.textHint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 新建/编辑分类底部弹窗
class _CategoryEditSheet extends ConsumerStatefulWidget {
  final CategoryType type;
  final Category? category; // null = 新建

  const _CategoryEditSheet({
    required this.type,
    this.category,
  });

  @override
  ConsumerState<_CategoryEditSheet> createState() =>
      _CategoryEditSheetState();
}

class _CategoryEditSheetState extends ConsumerState<_CategoryEditSheet> {
  late final TextEditingController _nameController;
  late String _iconCode;
  late int _color;
  bool _saving = false;

  /// 颜色预设（15 种常用色）
  static const List<int> _colors = [
    0xFFFF6B6B, // 红
    0xFF4ECDC4, // 青
    0xFFFFE66D, // 黄
    0xFFA8E6CF, // 绿
    0xFFDDA0DD, // 紫
    0xFFFF8A80, // 橙红
    0xFF82B1FF, // 蓝
    0xFFB388FF, // 紫罗兰
    0xFFFF80AB, // 粉
    0xFFCCBC90, // 卡其
    0xFF4CAF50, // 绿（深）
    0xFF8BC34A, // 浅绿
    0xFF00BCD4, // 青（深）
    0xFFFF9800, // 橙
    0xFF9E9E9E, // 灰
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _nameController = TextEditingController(text: c?.name ?? '');
    _iconCode = c?.iconCode ?? categoryIconMap.keys.first;
    _color = c?.color ?? _colors.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _onConfirm() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入分类名称')),
      );
      return;
    }
    setState(() => _saving = true);

    final notifier = ref.read(categoriesProvider.notifier);
    final now = DateTime.now();

    if (widget.category == null) {
      // 新建：取下一个 sortOrder
      final dao = ref.read(categoryDaoProvider);
      final sortOrder = await dao.getNextSortOrder(widget.type);
      final cat = Category(
        name: name,
        iconCode: _iconCode,
        color: _color,
        type: widget.type,
        sortOrder: sortOrder,
        isDefault: false,
        createdAt: now,
        updatedAt: now,
      );
      await notifier.addCategory(cat);
    } else {
      // 编辑（默认分类仅允许改名称/图标/颜色）
      final updated = widget.category!.copyWith(
        name: name,
        iconCode: _iconCode,
        color: _color,
        updatedAt: now,
      );
      await notifier.updateCategory(updated);
    }

    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }

  Future<void> _onDelete() async {
    if (widget.category == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除分类'),
        content: Text('确定要删除「${widget.category!.name}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref
          .read(categoriesProvider.notifier)
          .deleteCategory(widget.category!.id!);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.category != null;
    final canDelete = isEdit && !widget.category!.isDefault;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 顶部操作栏
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
                Text(
                  isEdit ? '编辑分类' : '新增分类',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: _saving ? null : _onConfirm,
                  child: const Text('确定'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 图标选择
                  const Text(
                    '图标',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categoryIconMap.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final code = categoryIconMap.keys.elementAt(index);
                        final selected = code == _iconCode;
                        return GestureDetector(
                          onTap: () =>
                              setState(() => _iconCode = code),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(_color).withOpacity(0.15),
                              border: Border.all(
                                color: selected
                                    ? Color(_color)
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              categoryIconMap[code],
                              color: Color(_color),
                              size: 24,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 颜色选择
                  const Text(
                    '颜色',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: _colors.map((c) {
                      final selected = c == _color;
                      return GestureDetector(
                        onTap: () => setState(() => _color = c),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(c),
                            border: Border.all(
                              color: selected
                                  ? Colors.black87
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  // 名称输入
                  const Text(
                    '名称',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    maxLength: 10,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: '请输入分类名称',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                  if (canDelete) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: _onDelete,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        label: const Text(
                          '删除此分类',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
