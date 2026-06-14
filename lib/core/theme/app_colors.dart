import 'package:flutter/material.dart';

/// App颜色常量
class AppColors {
  AppColors._();

  // 主色
  static const Color primary = Color(0xFF4A6CF7); // 靛蓝色主色调
  static const Color primaryLight = Color(0xFF7B93FA);
  static const Color primaryDark = Color(0xFF3151D4);

  // 收支颜色
  static const Color expense = Color(0xFFFF6B6B); // 支出-红色
  static const Color expenseLight = Color(0xFFFFE8E8);
  static const Color income = Color(0xFF4CAF50); // 收入-绿色
  static const Color incomeLight = Color(0xFFE8F5E9);

  // 背景色
  static const Color background = Color(0xFFF8F9FA);
  static const Color surface = Colors.white;
  static const Color cardBackground = Colors.white;

  // 文字颜色
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textHint = Color(0xFFBDBDBD);

  // 分隔线
  static const Color divider = Color(0xFFEEEEEE);

  // 键盘颜色
  static const Color keyboardBgExpense = Color(0xFFFFF0F0); // 支出模式键盘背景
  static const Color keyboardBgIncome = Color(0xFFF0FFF0); // 收入模式键盘背景
  static const Color keyboardKeyBg = Colors.white;
  static const Color keyboardKeyPress = Color(0xFFE0E0E0);

  // 分类默认色板
  static const List<Color> categoryColors = [
    Color(0xFFFF6B6B), // 红
    Color(0xFF4ECDC4), // 青
    Color(0xFFFFE66D), // 黄
    Color(0xFFA8E6CF), // 绿
    Color(0xFFDDA0DD), // 紫
    Color(0xFFFF8A80), // 浅红
    Color(0xFF82B1FF), // 蓝
    Color(0xFFB388FF), // 紫
    Color(0xFFFF80AB), // 粉
    Color(0xFFCCBC90), // 棕
    Color(0xFF4CAF50), // 深绿
    Color(0xFF00BCD4), // 青
  ];
}

/// 暗黑模式颜色常量
class DarkColors {
  DarkColors._();

  // 主色（保持与亮色一致）
  static const Color primary = AppColors.primary;
  static const Color primaryLight = AppColors.primaryLight;

  // 背景色
  static const Color surface = Color(0xFF1A1A2E);
  static const Color background = Color(0xFF121212);
  static const Color card = Color(0xFF1E1E32);

  // 文字颜色
  static const Color textPrimary = Color(0xFFE0E0E0);
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color textHint = Color(0xFF616161);

  // 分隔线
  static const Color divider = Color(0xFF2C2C3E);

  // 键盘颜色
  static const Color keyboardBg = Color(0xFF1E1E2E);
  static const Color keyboardKeyBg = Color(0xFF2A2A3E);
  static const Color keyboardKeyPress = Color(0xFF3A3A4E);
}