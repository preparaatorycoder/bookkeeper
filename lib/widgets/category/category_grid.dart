import 'package:flutter/material.dart';
import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';
import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';

/// 分类图标Widget
class CategoryIcon extends StatelessWidget {
  final String iconCode;
  final int color;
  final double size;

  const CategoryIcon({
    super.key,
    required this.iconCode,
    required this.color,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    // 先检查是否是已知的 Material Icon 名称，再判断是否为 Emoji
    final isKnownIcon = categoryIconMap.containsKey(iconCode);
    final isEmoji = !isKnownIcon &&
        iconCode.isNotEmpty &&
        iconCode.runes.length == 1 &&
        iconCode.runes.first > 0x2700; // Emoji Unicode 范围起点

    if (isEmoji) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Color(color).withOpacity(0.15),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            iconCode,
            style: TextStyle(fontSize: size * 0.45),
          ),
        ),
      );
    }

    // Material Icons映射
    final iconData = categoryIconMap[iconCode] ?? Icons.circle;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color(color).withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(
        iconData,
        color: Color(color),
        size: size * 0.5,
      ),
    );
  }
}

/// 分类选择网格Widget
class CategoryGrid extends StatelessWidget {
  final List<Category> categories;
  final int? selectedCategoryId;
  final ValueChanged<Category> onCategorySelected;

  /// 末尾"设置"入口的点击回调；为 null 时不显示入口
  final VoidCallback? onManageCategories;

  const CategoryGrid({
    super.key,
    required this.categories,
    this.selectedCategoryId,
    required this.onCategorySelected,
    this.onManageCategories,
  });

  @override
  Widget build(BuildContext context) {
    final hasManageEntry = onManageCategories != null;
    final itemCount = categories.length + (hasManageEntry ? 1 : 0);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        childAspectRatio: 0.9,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        // 末尾：分类管理入口
        if (hasManageEntry && index == categories.length) {
          return GestureDetector(
            onTap: onManageCategories,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.textHint, width: 1),
                  ),
                  child: const Icon(
                    Icons.more_horiz,
                    size: 20,
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '设置',
                  style: TextStyle(fontSize: 12, color: AppColors.textHint),
                ),
              ],
            ),
          );
        }

        final category = categories[index];
        final isSelected = category.id == selectedCategoryId;

        return GestureDetector(
          onTap: () => onCategorySelected(category),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: isSelected
                      ? Border.all(
                          color: Color(category.color),
                          width: 3,
                        )
                      : null,
                ),
                child: CategoryIcon(
                  iconCode: category.iconCode,
                  color: category.color,
                  size: 40,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                category.name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected
                      ? Color(category.color)
                      : AppColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 可选的 Material Icons 映射表
///
/// 同时被 [CategoryIcon] 和分类管理页面使用：
/// - [CategoryIcon] 通过 iconCode 查找对应 [IconData] 进行渲染
/// - 分类管理页面以此作为可选图标列表
const Map<String, IconData> categoryIconMap = {
  // 支出分类
  'restaurant': Icons.restaurant,
  'directions_car': Icons.directions_car,
  'shopping_bag': Icons.shopping_bag,
  'home': Icons.home,
  'sports_esports': Icons.sports_esports,
  'local_hospital': Icons.local_hospital,
  'school': Icons.school,
  'phone_android': Icons.phone_android,
  'checkroom': Icons.checkroom,
  'widgets': Icons.widgets,
  'pets': Icons.pets,
  'fitness_center': Icons.fitness_center,
  'local_cafe': Icons.local_cafe,
  'movie': Icons.movie,
  'flight_takeoff': Icons.flight_takeoff,
  'cake': Icons.cake,
  'emoji_food_beverage': Icons.emoji_food_beverage,
  'local_florist': Icons.local_florist,
  'baby_changing_station': Icons.baby_changing_station,
  // 收入分类
  'account_balance': Icons.account_balance,
  'card_giftcard': Icons.card_giftcard,
  'trending_up': Icons.trending_up,
  'work': Icons.work,
  'savings': Icons.savings,
  // 通用
  'more_horiz': Icons.more_horiz,
  'add_circle': Icons.add_circle,
};