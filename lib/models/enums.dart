// 枚举定义

/// 交易类型
enum TransactionType {
  expense(0, '支出'),
  income(1, '收入'),
  transferIn(2, '转入'),
  transferOut(3, '转出');

  const TransactionType(this.value, this.label);
  final int value;
  final String label;

  static TransactionType fromInt(int value) {
    return TransactionType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TransactionType.expense,
    );
  }
}

/// 分类类型（支出/收入）
enum CategoryType {
  expense(0, '支出'),
  income(1, '收入');

  const CategoryType(this.value, this.label);
  final int value;
  final String label;

  static CategoryType fromInt(int value) {
    return CategoryType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => CategoryType.expense,
    );
  }
}

/// 投资品种类型
enum InvestmentType {
  stock(0, '股票'),
  fund(1, '基金'),
  deposit(2, '存款理财');

  const InvestmentType(this.value, this.label);
  final int value;
  final String label;

  static InvestmentType fromInt(int value) {
    return InvestmentType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => InvestmentType.stock,
    );
  }
}

/// 投资持仓状态
enum InvestmentStatus {
  holding(0, '持有中'),
  closed(1, '已清仓');

  const InvestmentStatus(this.value, this.label);
  final int value;
  final String label;

  static InvestmentStatus fromInt(int value) {
    return InvestmentStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => InvestmentStatus.holding,
    );
  }
}

/// 投资交易类型
enum InvestmentActionType {
  buy(0, '买入'),
  sell(1, '卖出'),
  dividend(2, '分红'),
  subscribe(3, '申购'),
  redeem(4, '赎回');

  const InvestmentActionType(this.value, this.label);
  final int value;
  final String label;

  static InvestmentActionType fromInt(int value) {
    return InvestmentActionType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => InvestmentActionType.buy,
    );
  }
}

/// 预算周期类型
enum BudgetPeriod {
  monthly(0, '月度'),
  yearly(1, '年度');

  const BudgetPeriod(this.value, this.label);
  final int value;
  final String label;

  static BudgetPeriod fromInt(int value) {
    return BudgetPeriod.values.firstWhere(
      (e) => e.value == value,
      orElse: () => BudgetPeriod.monthly,
    );
  }
}