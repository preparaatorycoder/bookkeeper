import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bookkeeper/core/database/dao/transaction_dao.dart';
import 'package:bookkeeper/models/transaction.dart';
import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/providers/category_provider.dart';

/// TransactionDAO Provider
final transactionDaoProvider = Provider<TransactionDao>((ref) {
  return TransactionDao();
});

/// 交易列表状态
class TransactionsState {
  final DateTime selectedMonth;
  final List<Transaction> transactions;

  const TransactionsState({
    required this.selectedMonth,
    this.transactions = const [],
  });

  TransactionsState copyWith({
    DateTime? selectedMonth,
    List<Transaction>? transactions,
  }) {
    return TransactionsState(
      selectedMonth: selectedMonth ?? this.selectedMonth,
      transactions: transactions ?? this.transactions,
    );
  }
}

/// 交易列表 Provider
final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, TransactionsState>(
  TransactionsNotifier.new,
);

/// 当月支出总额 Provider
final monthlyExpenseProvider = Provider<AsyncValue<int>>((ref) {
  final asyncState = ref.watch(transactionsProvider);
  return asyncState.when(
    data: (state) {
      final month = state.selectedMonth;
      // 这里需要异步计算，简化处理：从transactions中sum
      final total = state.transactions
          .where((t) => t.type == TransactionType.expense)
          .fold<int>(0, (sum, t) => sum + t.amount);
      return AsyncValue.data(total);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

/// 当月收入总额 Provider
final monthlyIncomeProvider = Provider<AsyncValue<int>>((ref) {
  final asyncState = ref.watch(transactionsProvider);
  return asyncState.when(
    data: (state) {
      final total = state.transactions
          .where((t) => t.type == TransactionType.income)
          .fold<int>(0, (sum, t) => sum + t.amount);
      return AsyncValue.data(total);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

/// 分类统计 Provider
final categoryStatsProvider = Provider<AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final asyncState = ref.watch(transactionsProvider);
  return asyncState.when(
    data: (state) {
      // 按分类汇总
      final Map<int, Map<String, dynamic>> stats = {};
      for (final t in state.transactions) {
        if (t.type != TransactionType.expense) continue;
        final cat = t.category;
        if (cat == null) continue;

        if (stats.containsKey(cat.id)) {
          stats[cat.id]!['total_amount'] =
              (stats[cat.id]!['total_amount'] as int) + t.amount;
          stats[cat.id]!['count'] =
              (stats[cat.id]!['count'] as int) + 1;
        } else {
          stats[cat.id!] = {
            'id': cat.id,
            'name': cat.name,
            'icon_code': cat.iconCode,
            'color': cat.color,
            'type': cat.type.value,
            'total_amount': t.amount,
            'count': 1,
          };
        }
      }

      final result = stats.values.toList();
      result.sort((a, b) =>
          (b['total_amount'] as int).compareTo(a['total_amount'] as int));
      return AsyncValue.data(result);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

/// 今日收支摘要 Provider
final todaySummaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final dao = ref.read(transactionDaoProvider);
  return dao.getTodaySummary();
});

/// 交易状态管理
class TransactionsNotifier extends AsyncNotifier<TransactionsState> {
  @override
  Future<TransactionsState> build() async {
    final now = DateTime.now();
    final dao = ref.read(transactionDaoProvider);
    final transactions = await dao.getByMonth(now.year, now.month);

    return TransactionsState(
      selectedMonth: DateTime(now.year, now.month),
      transactions: transactions,
    );
  }

  /// 切换月份
  Future<void> changeMonth(DateTime month) async {
    final dao = ref.read(transactionDaoProvider);
    final transactions = await dao.getByMonth(month.year, month.month);

    state = AsyncValue.data(TransactionsState(
      selectedMonth: month,
      transactions: transactions,
    ));
  }

  /// 添加交易（保存后刷新列表）
  Future<void> addTransaction(Transaction transaction) async {
    final dao = ref.read(transactionDaoProvider);
    await dao.insert(transaction);
    // 刷新当月数据
    ref.invalidateSelf();
  }

  /// 更新交易
  Future<void> updateTransaction(Transaction transaction) async {
    final dao = ref.read(transactionDaoProvider);
    await dao.update(transaction);
    ref.invalidateSelf();
  }

  /// 删除交易（软删除）
  Future<void> deleteTransaction(int id) async {
    final dao = ref.read(transactionDaoProvider);
    await dao.softDelete(id);
    ref.invalidateSelf();
  }
}