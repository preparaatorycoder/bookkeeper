import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';
import 'package:bookkeeper/models/transaction.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/providers/transaction_provider.dart';
import 'package:bookkeeper/widgets/transaction/transaction_list_tile.dart';
import 'package:bookkeeper/widgets/common/common_widgets.dart';
import 'package:bookkeeper/widgets/animation/fade_in.dart';
import 'package:bookkeeper/widgets/animation/scale_in.dart';
import 'package:bookkeeper/widgets/animation/slide_in.dart';
import 'package:bookkeeper/widgets/animation/staggered_list.dart';
import 'package:bookkeeper/widgets/gold/gold_section.dart';

/// 首页 - 今日摘要 + 快捷操作 + 月度汇总 + 饼图 + 交易列表
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('极速记账'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: 搜索功能
            },
          ),
        ],
      ),
      body: AsyncWidget<TransactionsState>(
        value: asyncState,
        loading: const LoadingWidget(message: '加载中...'),
        error: (e, retry) => ErrorDisplay(
          message: '加载失败: $e',
          onRetry: () => ref.invalidate(transactionsProvider),
        ),
        data: (state) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(transactionsProvider);
            ref.invalidate(todaySummaryProvider);
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 100),
            children: [
              // 今日摘要行 - 渐入动画
              FadeIn(duration: const Duration(milliseconds: 400), child: _buildTodaySummary()),
              const SizedBox(height: 4),
              // 快捷操作按钮行 - 滑入动画
              SlideIn(
                duration: const Duration(milliseconds: 400),
                delay: 100,
                offset: const Offset(0, 0.1),
                child: _buildQuickActions(),
              ),
              const SizedBox(height: 12),
              // 月份切换 - 交叉渐变动画
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _buildMonthSelector(state.selectedMonth),
              ),
              const SizedBox(height: 8),
              // 横向滑动汇总卡片（PageView）- 缩放动画
              ScaleIn(
                duration: const Duration(milliseconds: 500),
                delay: 200,
                child: _buildSummaryPageView(state),
              ),
              const SizedBox(height: 16),
              // 黄金板块
              const GoldSection(),
              const SizedBox(height: 16),
              // 分类统计饼图 - 渐入动画
              FadeIn(
                duration: const Duration(milliseconds: 500),
                delay: 300,
                child: _buildCategorySection(),
              ),
              const SizedBox(height: 16),
              // 按日期分组交易列表
              _buildTransactionSection(state.transactions),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== 今日摘要行 ====================

  Widget _buildTodaySummary() {
    final todaySummaryAsync = ref.watch(todaySummaryProvider);

    return todaySummaryAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (summary) {
        final expense = (summary['total_expense'] as int?) ?? 0;
        final income = (summary['total_income'] as int?) ?? 0;
        final count = (summary['count'] as int?) ?? 0;

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildTodayItem('今日支出', expense, AppColors.expense, Icons.arrow_upward),
              Container(width: 1, height: 32, color: AppColors.divider),
              _buildTodayItem('今日收入', income, AppColors.income, Icons.arrow_downward),
              Container(width: 1, height: 32, color: AppColors.divider),
              _buildTodayItem('笔数', count, AppColors.primary, Icons.receipt_outlined, isCount: true),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTodayItem(String label, int amount, Color color, IconData icon, {bool isCount = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              isCount ? '$amount' : '¥${_formatAmount(amount)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== 快捷操作按钮行 ====================

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildActionButton(Icons.add_circle_outline, '记一笔', () => context.go('/record')),
          _buildActionButton(Icons.bar_chart_outlined, '统计', () => context.go('/statistics')),
          _buildActionButton(Icons.account_balance_wallet_outlined, '预算', () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('预算功能即将上线')),
            );
          }),
          _buildActionButton(Icons.ios_share_outlined, '导出', () => context.go('/export')),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  // ==================== 月份切换器 ====================

  Widget _buildMonthSelector(DateTime selectedMonth) {
    return Padding(
      key: ValueKey(selectedMonth),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _changeMonth(-1),
          ),
          GestureDetector(
            onTap: () => _showMonthPicker(context),
            child: Text(
              '${selectedMonth.year}年${selectedMonth.month}月',
              style: AppTextStyles.titleMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _changeMonth(1),
          ),
        ],
      ),
    );
  }

  // ==================== 横向滑动汇总卡片（PageView） ====================

  Widget _buildSummaryPageView(TransactionsState state) {
    final expenseTotal = state.transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (sum, t) => sum + t.amount);
    final incomeTotal = state.transactions
        .where((t) => t.type == TransactionType.income)
        .fold<int>(0, (sum, t) => sum + t.amount);
    final balance = incomeTotal - expenseTotal;

    return Column(
      children: [
        SizedBox(
          height: 130,
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            children: [
              _buildMonthlySummaryCard(expenseTotal, incomeTotal, balance),
              _buildBudgetProgressCard(expenseTotal, state.selectedMonth),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _buildPageIndicator(2, _currentPage),
      ],
    );
  }

  /// 第1页：月度汇总卡片
  Widget _buildMonthlySummaryCard(int expenseTotal, int incomeTotal, int balance) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primaryLight,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem('支出', expenseTotal, AppColors.expense),
              _buildSummaryItem('收入', incomeTotal, AppColors.income),
              _buildSummaryItem('结余', balance.abs(),
                  balance >= 0 ? AppColors.income : AppColors.expense),
            ],
          ),
        ],
      ),
    );
  }

  /// 第2页：支出概览卡片
  Widget _buildBudgetProgressCard(int expenseTotal, DateTime month) {
    final now = DateTime.now();
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final currentDay = month.year == now.year && month.month == now.month
        ? now.day
        : daysInMonth;
    final daysPassed = currentDay.clamp(1, daysInMonth);
    final dailyAvg = expenseTotal ~/ daysPassed;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLight,
            AppColors.primary.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            '日均支出',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            '¥${_formatAmount(dailyAvg)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${month.month}月已支出 ¥${_formatAmount(expenseTotal)}  /  ${daysPassed}天',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, int amount, Color color) {
    final prefix = label == '支出' ? '-' : (label == '收入' ? '+' : '');
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 4),
        Text(
          '$prefix¥${_formatAmount(amount)}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildPageIndicator(int count, int currentIndex) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        count,
        (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: currentIndex == index ? 20 : 8,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: currentIndex == index ? AppColors.primary : Colors.grey[300],
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }

  // ==================== 分类统计区域 ====================

  Widget _buildCategorySection() {
    final asyncStats = ref.watch(categoryStatsProvider);

    return asyncStats.when(
      loading: () => const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => const SizedBox.shrink(),
      data: (stats) {
        if (stats.isEmpty) {
          return const SizedBox.shrink();
        }

        final totalExpense = stats.fold<int>(
          0,
          (sum, s) => sum + (s['total_amount'] as int),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '分类统计',
                    style: AppTextStyles.titleSmall,
                  ),
                  TextButton(
                    onPressed: () => context.go('/statistics'),
                    child: const Text('查看详情'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // 饼图
            SizedBox(
              height: 180,
              child: _buildPieChart(stats, totalExpense),
            ),
            const SizedBox(height: 8),
            // 分类列表（取前5）
            ...stats.take(5).map((stat) => _buildCategoryItem(stat, totalExpense)),
          ],
        );
      },
    );
  }

  Widget _buildPieChart(List<Map<String, dynamic>> stats, int total) {
    final sections = stats.take(8).map((stat) {
      final color = Color(stat['color'] as int);
      final value = (stat['total_amount'] as int).toDouble();
      final percentage = total > 0 ? value / total : 0.0;

      return PieChartSectionData(
        color: color,
        value: value,
        radius: 60,
        title: percentage > 0.05
            ? '${(percentage * 100).toStringAsFixed(1)}%'
            : '',
        titleStyle: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        startDegreeOffset: -90,
      ),
    );
  }

  Widget _buildCategoryItem(Map<String, dynamic> stat, int total) {
    final name = stat['name'] as String;
    final amount = stat['total_amount'] as int;
    final color = Color(stat['color'] as int);
    final iconCode = stat['icon_code'] as String;
    final percentage = total > 0 ? amount / total : 0.0;
    final iconData = _iconMap[iconCode] ?? Icons.circle;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(name, style: AppTextStyles.bodyMedium),
                    Text(
                      '¥${_formatAmount(amount)}',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percentage,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation(color),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 按日期分组交易列表 ====================

  Widget _buildTransactionSection(List<Transaction> transactions) {
    if (transactions.isEmpty) {
      return const EmptyState(
        icon: Icons.receipt_long_outlined,
        title: '暂无记录',
        subtitle: '点击底部按钮开始记账',
      );
    }

    final grouped = _groupByDate(transactions);
    final sortedDates = grouped.keys.toList()
      ..sort((a, b) => int.parse(b).compareTo(int.parse(a)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Text('交易记录', style: AppTextStyles.titleSmall),
        ),
        ...sortedDates.map((dateKey) {
          final dateTransactions = grouped[dateKey]!;
          final date = DateTime.fromMillisecondsSinceEpoch(int.parse(dateKey));
          return Column(
            children: [
              // 日期头
              _buildDateHeader(date, dateTransactions),
              // 该日期的交易列表（交错动效）
              StaggeredListAnimation(
                staggerDelay: 30,
                itemDuration: const Duration(milliseconds: 250),
                children: dateTransactions.map((t) => _buildDismissibleTile(t)).toList(),
              ),
            ],
          );
        }),
      ],
    );
  }

  /// 按日期分组（按自然日）
  Map<String, List<Transaction>> _groupByDate(List<Transaction> transactions) {
    final Map<String, List<Transaction>> grouped = {};
    for (final t in transactions) {
      final dateOnly = DateTime(
        t.transactionDate.year,
        t.transactionDate.month,
        t.transactionDate.day,
      );
      final key = dateOnly.millisecondsSinceEpoch.toString();
      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(t);
    }
    return grouped;
  }

  /// 日期头格式
  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return '今天';
    if (dateOnly == today.subtract(const Duration(days: 1))) return '昨天';
    if (dateOnly == today.subtract(const Duration(days: 2))) return '前天';
    if (dateOnly.year == now.year) {
      return '${dateOnly.month}月${dateOnly.day}日';
    }
    return '${dateOnly.year}年${dateOnly.month}月${dateOnly.day}日';
  }

  /// 单日合计
  String _formatDayTotal(List<Transaction> transactions) {
    final expenseTotal = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (sum, t) => sum + t.amount);
    final incomeTotal = transactions
        .where((t) => t.type == TransactionType.income)
        .fold<int>(0, (sum, t) => sum + t.amount);

    if (incomeTotal > 0 && expenseTotal > 0) {
      return '支出 ¥${_formatAmount(expenseTotal)}  收入 ¥${_formatAmount(incomeTotal)}';
    }
    if (expenseTotal > 0) {
      return '支出 ¥${_formatAmount(expenseTotal)}';
    }
    if (incomeTotal > 0) {
      return '收入 ¥${_formatAmount(incomeTotal)}';
    }
    return '';
  }

  Widget _buildDateHeader(DateTime date, List<Transaction> transactions) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Text(
            _formatDateHeader(date),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          if (transactions.isNotEmpty)
            Text(
              _formatDayTotal(transactions),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textHint,
              ),
            ),
        ],
      ),
    );
  }

  // ==================== 滑动删除 ====================

  Widget _buildDismissibleTile(Transaction transaction) {
    return Dismissible(
      key: ValueKey('transaction_${transaction.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        final confirmed = await _showDeleteConfirmDialog(transaction);
        return confirmed;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: AppColors.expense,
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      child: Column(
        children: [
          TransactionListTile(
            transaction: transaction,
          ),
          const Divider(height: 1, indent: 68),
        ],
      ),
    );
  }

  /// 删除确认对话框
  Future<bool> _showDeleteConfirmDialog(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除记录'),
        content: const Text('确定要删除这条记录吗？此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.expense),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true && transaction.id != null) {
      await ref.read(transactionsProvider.notifier).deleteTransaction(transaction.id!);
      return true;
    }
    return false;
  }

  // ==================== 月份切换 ====================

  Future<void> _changeMonth(int delta) async {
    final state = ref.read(transactionsProvider).valueOrNull;
    if (state == null) return;
    final newMonth = DateTime(
      state.selectedMonth.year,
      state.selectedMonth.month + delta,
    );
    await ref.read(transactionsProvider.notifier).changeMonth(newMonth);
  }

  Future<void> _showMonthPicker(BuildContext context) async {
    final state = ref.read(transactionsProvider).valueOrNull;
    if (state == null) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: state.selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('zh', 'CN'),
    );

    if (picked != null) {
      await ref.read(transactionsProvider.notifier).changeMonth(picked);
    }
  }

  // ==================== 工具函数 ====================

  String _formatAmount(int fen) {
    final yuan = fen / 100;
    if (yuan == yuan.roundToDouble()) {
      return yuan.toInt().toString();
    }
    return yuan.toStringAsFixed(2);
  }

  static const Map<String, IconData> _iconMap = {
    'restaurant': Icons.restaurant,
    'directions_car': Icons.directions_car,
    'shopping_bag': Icons.shopping_bag,
    'home': Icons.home,
    'sports_esports': Icons.sports_esports,
    'local_hospital': Icons.local_hospital,
    'school': Icons.school,
    'phone_android': Icons.phone_android,
    'checkroom': Icons.checkroom,
    'widgets': Icons.widgets,
    'account_balance': Icons.account_balance,
    'card_giftcard': Icons.card_giftcard,
    'trending_up': Icons.trending_up,
    'work': Icons.work,
    'more_horiz': Icons.more_horiz,
  };
}
