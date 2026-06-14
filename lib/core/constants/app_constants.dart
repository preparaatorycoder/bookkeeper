// 常量定义
class AppConstants {
  AppConstants._();

  // 数据库
  static const String dbName = 'bookkeeper.db';
  static const int dbVersion = 1;

  // 金额限制
  static const int maxAmountYuan = 999999; // 最大金额（元）
  static const int maxAmountFen = maxAmountYuan * 100; // 最大金额（分）

  // 默认分类数量
  static const int defaultExpenseCategoryCount = 10;
  static const int defaultIncomeCategoryCount = 5;

  // 日期格式
  static const String monthFormat = 'yyyy-MM';
  static const String dateFormat = 'yyyy-MM-dd';
  static const String timeFormat = 'HH:mm';

  // 路由路径
  static const String homeRoute = '/';
  static const String recordRoute = '/record';
  static const String statisticsRoute = '/statistics';
  static const String profileRoute = '/profile';
  static const String budgetRoute = '/budget';
  static const String investmentRoute = '/investment';
  static const String categoryRoute = '/category';
  static const String exportRoute = '/export';
}