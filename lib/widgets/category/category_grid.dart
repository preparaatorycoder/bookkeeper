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
    final isEmoji = iconCode.isNotEmpty && iconCode.runes.length > 1;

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
    final iconData = _iconMap[iconCode] ?? Icons.circle;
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

  const CategoryGrid({
    super.key,
    required this.categories,
    this.selectedCategoryId,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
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
      itemCount: categories.length,
      itemBuilder: (context, index) {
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

// Material Icons 映射表
const Map<String, IconData> _iconMap = {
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
  // 收入分类
  'account_balance': Icons.account_balance,
  'card_giftcard': Icons.card_giftcard,
  'trending_up': Icons.trending_up,
  'work': Icons.work,
  'more_horiz': Icons.more_horiz,
  // 通用
  'add_circle': Icons.add_circle,
};