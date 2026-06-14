import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';

/// 交易记录模型
/// 金额以"分"为单位整数存储，避免浮点精度问题
class Transaction {
  final int? id;
  final int amount; // 金额（分），正数
  final TransactionType type;
  final int categoryId;
  final String note;
  final DateTime transactionDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted; // 软删除标记

  // 关联的分类对象（查询时JOIN填充）
  final Category? category;

  const Transaction({
    this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.note = '',
    required this.transactionDate,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.category,
  });

  Transaction copyWith({
    int? id,
    int? amount,
    TransactionType? type,
    int? categoryId,
    String? note,
    DateTime? transactionDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    Category? category,
  }) {
    return Transaction(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      category: category ?? this.category,
    );
  }

  factory Transaction.fromMap(Map<String, dynamic> map, {Category? category}) {
    return Transaction(
      id: map['id'] as int?,
      amount: map['amount'] as int,
      type: TransactionType.fromInt(map['type'] as int),
      categoryId: map['category_id'] as int,
      note: (map['note'] as String?) ?? '',
      transactionDate: DateTime.fromMillisecondsSinceEpoch(
        map['transaction_date'] as int,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      isDeleted: (map['is_deleted'] as int?) == 1,
      category: category,
    );
  }

  /// 从带JOIN结果的Map构建（包含分类信息）
  factory Transaction.fromMapWithCategory(Map<String, dynamic> map) {
    final category = Category.fromMap({
      'id': map['category_id'],
      'name': map['category_name'],
      'icon_code': map['category_icon_code'],
      'color': map['category_color'],
      'type': map['category_type'],
      'sort_order': map['category_sort_order'] ?? 0,
      'is_default': map['category_is_default'] ?? 0,
      'is_active': map['category_is_active'] ?? 1,
      'created_at': map['category_created_at'] ?? 0,
      'updated_at': map['category_updated_at'] ?? 0,
    });

    return Transaction.fromMap(map, category: category);
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'amount': amount,
      'type': type.value,
      'category_id': categoryId,
      'note': note,
      'transaction_date': transactionDate.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  /// 格式化金额显示（分→元）
  String get amountDisplay => MoneyUtils.formatFen(amount);

  /// 格式化日期显示
  String get dateDisplay {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(
      transactionDate.year,
      transactionDate.month,
      transactionDate.day,
    );

    if (date == today) return '今天';
    if (date == today.subtract(const Duration(days: 1))) return '昨天';

    return '${transactionDate.month.toString().padLeft(2, '0')}-${transactionDate.day.toString().padLeft(2, '0')}';
  }

  @override
  String toString() =>
      'Transaction(id: $id, amount: $amount, type: $type, categoryId: $categoryId)';
}

/// 金额工具类
class MoneyUtils {
  MoneyUtils._();

  /// 分转元字符串，如 12550 → "125.50"
  static String formatFen(int fen) {
    final yuan = fen / 100;
    return yuan.toStringAsFixed(2);
  }

  /// 分转元显示字符串，带千分位，如 125500 → "1,255.00"
  static String formatFenWithComma(int fen) {
    final yuan = fen / 100;
    final parts = yuan.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    // 添加千分位逗号
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(intPart[i]);
    }
    return '$buffer.$decPart';
  }

  /// 元字符串转分，如 "125.50" → 12550
  static int yuanToFen(String yuanStr) {
    final dotIndex = yuanStr.indexOf('.');
    if (dotIndex == -1) {
      // 无小数，直接转
      return (int.tryParse(yuanStr) ?? 0) * 100;
    }

    final intPart = yuanStr.substring(0, dotIndex);
    var decPart = yuanStr.substring(dotIndex + 1);

    // 补齐2位小数
    if (decPart.length == 1) {
      decPart = '${decPart}0';
    } else if (decPart.length > 2) {
      decPart = decPart.substring(0, 2);
    }

    final intVal = int.tryParse(intPart) ?? 0;
    final decVal = int.tryParse(decPart) ?? 0;

    return intVal * 100 + (intVal >= 0 ? decVal : -decVal);
  }

  /// 格式化为带¥符号的显示，如 ¥125.50
  static String formatWithSymbol(int fen, {bool withSign = false}) {
    final str = formatFen(fen);
    if (withSign && fen > 0) {
      return '+¥$str';
    }
    return '¥$str';
  }
}