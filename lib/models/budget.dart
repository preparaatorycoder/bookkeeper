import 'package:bookkeeper/models/enums.dart';

/// 预算模型
class Budget {
  final int? id;
  final int categoryId; // 分类ID，0表示总预算
  final int amount; // 预算金额（分）
  final String month; // 'YYYY-MM' 格式
  final bool isRecurring; // 是否每月重复
  final DateTime createdAt;
  final DateTime updatedAt;

  const Budget({
    this.id,
    required this.categoryId,
    required this.amount,
    required this.month,
    this.isRecurring = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Budget copyWith({
    int? id,
    int? categoryId,
    int? amount,
    String? month,
    bool? isRecurring,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      month: month ?? this.month,
      isRecurring: isRecurring ?? this.isRecurring,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as int?,
      categoryId: map['category_id'] as int,
      amount: map['amount'] as int,
      month: map['month'] as String,
      isRecurring: (map['is_recurring'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'category_id': categoryId,
      'amount': amount,
      'month': month,
      'is_recurring': isRecurring ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  @override
  String toString() =>
      'Budget(id: $id, categoryId: $categoryId, amount: $amount, month: $month)';
}