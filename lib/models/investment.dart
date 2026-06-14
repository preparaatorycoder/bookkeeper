import 'dart:math' as math;
import 'package:bookkeeper/models/enums.dart';

/// 投资产品/持仓模型
class Investment {
  final int? id;
  final String name; // 产品名称
  final String code; // 股票/基金代码
  final InvestmentType type;
  final InvestmentStatus status;
  final int totalCost; // 总投入（分）
  final int totalQuantity; // 持有数量/份额
  final int currentValue; // 当前市值（分）
  final int annualRate; // 年化利率（万分比，3.5% → 350）
  final DateTime? maturityDate; // 到期日（存款理财）
  final DateTime createdAt;
  final DateTime updatedAt;

  const Investment({
    this.id,
    required this.name,
    this.code = '',
    required this.type,
    this.status = InvestmentStatus.holding,
    this.totalCost = 0,
    this.totalQuantity = 0,
    this.currentValue = 0,
    this.annualRate = 0,
    this.maturityDate,
    required this.createdAt,
    required this.updatedAt,
  });

  Investment copyWith({
    int? id,
    String? name,
    String? code,
    InvestmentType? type,
    InvestmentStatus? status,
    int? totalCost,
    int? totalQuantity,
    int? currentValue,
    int? annualRate,
    DateTime? maturityDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Investment(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      type: type ?? this.type,
      status: status ?? this.status,
      totalCost: totalCost ?? this.totalCost,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      currentValue: currentValue ?? this.currentValue,
      annualRate: annualRate ?? this.annualRate,
      maturityDate: maturityDate ?? this.maturityDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Investment.fromMap(Map<String, dynamic> map) {
    return Investment(
      id: map['id'] as int?,
      name: map['name'] as String,
      code: (map['code'] as String?) ?? '',
      type: InvestmentType.fromInt(map['type'] as int),
      status: InvestmentStatus.fromInt(map['status'] as int),
      totalCost: (map['total_cost'] as int?) ?? 0,
      totalQuantity: (map['total_amount'] as int?) ?? 0,
      currentValue: (map['current_value'] as int?) ?? 0,
      annualRate: (map['annual_rate'] as int?) ?? 0,
      maturityDate: map['maturity_date'] != null &&
              (map['maturity_date'] as int) != 0
          ? DateTime.fromMillisecondsSinceEpoch(map['maturity_date'] as int)
          : null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'code': code,
      'type': type.value,
      'status': status.value,
      'total_cost': totalCost,
      'total_amount': totalQuantity,
      'current_value': currentValue,
      'annual_rate': annualRate,
      'maturity_date': maturityDate?.millisecondsSinceEpoch ?? 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  // 计算属性

  /// 盈亏额（分）
  int get profitLoss => currentValue - totalCost;

  /// 收益率（百分比）
  double get profitRate =>
      totalCost == 0 ? 0 : (profitLoss / totalCost) * 100;

  /// 持仓成本（分/股 或 分/份）
  int get averageCost =>
      totalQuantity == 0 ? 0 : totalCost ~/ totalQuantity;

  /// 日利息（分）— 存款理财专用
  int get dailyInterest =>
      annualRate == 0 ? 0 : (totalCost * annualRate ~/ 10000) ~/ 365;

  /// 预期总利息（分）— 存款理财专用
  int get expectedTotalInterest {
    if (maturityDate == null || annualRate == 0) return 0;
    final days = maturityDate!.difference(createdAt).inDays;
    return dailyInterest * days;
  }

  /// 年化收益率
  double annualizedReturn() {
    final days = DateTime.now().difference(createdAt).inDays;
    if (days <= 0 || totalCost <= 0) return 0;
    final totalReturn = currentValue / totalCost;
    return (math.pow(totalReturn, 365 / days) - 1) * 100;
  }

  @override
  String toString() =>
      'Investment(id: $id, name: $name, type: $type, status: $status)';
}