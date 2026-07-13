/// 黄金资产模型
class GoldAsset {
  final int? id;
  final String name;
  final int weight; // 克重 × 100（如 5000 = 50.00g）
  final int buyPrice; // 每克买入价（分），如 58000 = 580元/克
  final DateTime buyDate;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;

  const GoldAsset({
    this.id,
    required this.name,
    required this.weight,
    required this.buyPrice,
    required this.buyDate,
    this.note = '',
    required this.createdAt,
    required this.updatedAt,
  });

  GoldAsset copyWith({
    int? id,
    String? name,
    int? weight,
    int? buyPrice,
    DateTime? buyDate,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return GoldAsset(
      id: id ?? this.id,
      name: name ?? this.name,
      weight: weight ?? this.weight,
      buyPrice: buyPrice ?? this.buyPrice,
      buyDate: buyDate ?? this.buyDate,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory GoldAsset.fromMap(Map<String, dynamic> map) {
    return GoldAsset(
      id: map['id'] as int?,
      name: map['name'] as String,
      weight: map['weight'] as int,
      buyPrice: map['buy_price'] as int,
      buyDate: DateTime.fromMillisecondsSinceEpoch(map['buy_date'] as int),
      note: (map['note'] as String?) ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'weight': weight,
      'buy_price': buyPrice,
      'buy_date': buyDate.millisecondsSinceEpoch,
      'note': note,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// 总买入成本（分）
  int get totalCost => buyPrice * weight ~/ 100;

  /// 当前市值（分）
  int currentValue(int currentGoldPrice) =>
      currentGoldPrice * weight ~/ 100;

  /// 盈亏（分）
  int profit(int currentGoldPrice) =>
      currentValue(currentGoldPrice) - totalCost;

  /// 收益率
  double profitRate(int currentGoldPrice) =>
      totalCost == 0 ? 0 : profit(currentGoldPrice) / totalCost * 100;

  /// 格式化克重
  String get formattedWeight => '${(weight / 100).toStringAsFixed(2)}g';

  @override
  String toString() =>
      'GoldAsset(id: $id, name: $name, weight: $weight, buyPrice: $buyPrice)';
}
