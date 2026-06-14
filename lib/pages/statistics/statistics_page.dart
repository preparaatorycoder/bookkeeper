import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/providers/transaction_provider.dart';
import 'package:bookkeeper/widgets/common/common_widgets.dart';

/// 统计页 - 饼图 + 折线图 + 柱状图
class StatisticsPage extends ConsumerWidget {
  const StatisticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('统计'),
      ),
      body: AsyncWidget<TransactionsState>(
        value: asyncState,
        loading: const LoadingWidget(message: '加载中...'),
        error: (e, retry) => ErrorDisplay(
          message: '加载失败: $e',
          onRetry: () => ref.invalidate(transactionsProvider),
        ),
        data: (state) {
          final expenseTotal = state.transactions
              .where((t) => t.type == TransactionType.expense)
              .fold<int>(0, (sum, t) => sum + t.amount);
          final incomeTotal = state.transactions
              .where((t) => t.type == TransactionType.income)
              .fold<int>(0, (sum, t) => sum + t.amount);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 月份切换
              _buildMonthHeader(context, ref, state.selectedMonth),

              const SizedBox(height: 16),

              // 收支概览
              _buildOverviewCard(expenseTotal, incomeTotal),

              const SizedBox(height: 16),

              // 占位：图表区域（P1完善）
              _buildChartPlaceholder(context, '分类占比', '饼图将在下一版本完善'),
              const SizedBox(height: 12),
              _buildChartPlaceholder(context, '趋势图', '折线图将在下一版本完善'),
              const SizedBox(height: 12),
              _buildChartPlaceholder(context, '收支对比', '柱状图将在下一版本完善'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMonthHeader(BuildContext context, WidgetRef ref, DateTime selectedMonth) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _changeMonth(ref, -1),
        ),
        Text(
          '${selectedMonth.year}年${selectedMonth.month}月',
          style: AppTextStyles.titleMedium,
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _changeMonth(ref, 1),
        ),
      ],
    );
  }

  Widget _buildOverviewCard(int expenseTotal, int incomeTotal) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildOverviewItem('支出', expenseTotal, AppColors.expense),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildOverviewItem('收入', incomeTotal, AppColors.income),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildOverviewItem('结余', incomeTotal - expenseTotal, Colors.white),
        ],
      ),
    );
  }

  Widget _buildOverviewItem(String label, int amount, Color color) {
    final prefix = label == '支出' ? '-' : (label == '收入' ? '+' : '');
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 4),
        Text(
          '$prefix¥${_formatAmount(amount.abs())}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildChartPlaceholder(BuildContext context, String title, String subtitle) {
    final theme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleSmall),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                Icon(Icons.bar_chart, size: 48, color: theme.onSurfaceVariant.withValues(alpha: 0.3)),
                const SizedBox(height: 8),
                Text(subtitle, style: TextStyle(color: theme.onSurfaceVariant.withValues(alpha: 0.5), fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _changeMonth(WidgetRef ref, int delta) {
    final state = ref.read(transactionsProvider).valueOrNull;
    if (state == null) return;
    final newMonth = DateTime(
      state.selectedMonth.year,
      state.selectedMonth.month + delta,
    );
    ref.read(transactionsProvider.notifier).changeMonth(newMonth);
  }

  String _formatAmount(int fen) {
    final yuan = fen / 100;
    if (yuan == yuan.roundToDouble()) {
      return yuan.toInt().toString();
    }
    return yuan.toStringAsFixed(2);
  }
}