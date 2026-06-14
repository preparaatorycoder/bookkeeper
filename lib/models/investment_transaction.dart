import 'package:bookkeeper/models/enums.dart';

/// 投资交易明细模型
class InvestmentTransaction {
  final int? id;
  final int investmentId;
  final InvestmentActionType type;
  final int amount; // 金额（分）
  final int price; // 单价（分），基金为净值×10000
  final int quantity; // 数量/份额
  final int fee; // 手续费（分）
  final String note;
  final DateTime transactionDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const InvestmentTransaction({
    this.id,
    required this.investmentId,
    required this.type,
    required this.amount,
    required this.price,
    required this.quantity,
    this.fee = 0,
    this.note = '',
    required this.transactionDate,
    required this.createdAt,
    required this.updatedAt,
  });

  InvestmentTransaction copyWith({
    int? id,
    int? investmentId,
    InvestmentActionType? type,
    int? amount,
    int? price,
    int? quantity,
    int? fee,
    String? note,
    DateTime? transactionDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return InvestmentTransaction(
      id: id ?? this.id,
      investmentId: investmentId ?? this.investmentId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      fee: fee ?? this.fee,
      note: note ?? this.note,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory InvestmentTransaction.fromMap(Map<String, dynamic> map) {
    return InvestmentTransaction(
      id: map['id'] as int?,
      investmentId: map['investment_id'] as int,
      type: InvestmentActionType.fromInt(map['type'] as int),
      amount: map['amount'] as int,
      price: map['price'] as int,
      quantity: map['quantity'] as int,
      fee: (map['fee'] as int?) ?? 0,
      note: (map['note'] as String?) ?? '',
      transactionDate:
          DateTime.fromMillisecondsSinceEpoch(map['transaction_date'] as int),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'investment_id': investmentId,
      'type': type.value,
      'amount': amount,
      'price': price,
      'quantity': quantity,
      'fee': fee,
      'note': note,
      'transaction_date': transactionDate.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  @override
  String toString() =>
      'InvestmentTransaction(id: $id, investmentId: $investmentId, type: $type, amount: $amount)';
}