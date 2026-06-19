import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:bookkeeper/core/database/dao/transaction_dao.dart';
import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/models/transaction.dart';
import 'package:bookkeeper/providers/transaction_provider.dart';
import 'package:bookkeeper/widgets/common/common_widgets.dart';

/// 时间范围
enum TimeRange { week, month, year }

/// 趋势类型（支出/收入）
enum TrendType { expense, income }

extension TrendTypeLabel on TrendType {
  String get label => this == TrendType.expense ? '支出' : '收入';
  TransactionType get transactionType =>
      this == TrendType.expense ? TransactionType.expense : TransactionType.income;
}

/// 统计页 - 周/月/年时间范围 + 趋势折线图/分类饼图 + 支出排行榜
class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  // ===== 内部状态 =====
  TimeRange _timeRange = TimeRange.month;
  TrendType _trendType = TrendType.expense;
  bool _showPieChart = false;

  /// 月视图选中的月份（年月日都为1）
  late DateTime _selectedMonth;

  /// 周视图选中的周一
  late DateTime _weekStart;

  /// 年视图相对当前年的偏移：0=今年，-1=去年
  int _yearOffset = 0;

  /// 数据 Future（随时间范围/选择日期变化而刷新）
  late Future<List<Transaction>> _transactionsFuture;

  /// 分类图标映射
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

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _weekStart = _mondayOf(now);
    _reloadTransactions();
  }

  // ===== 日期工具 =====

  /// 计算给定日期所在周的周一（DateTime.weekday: Monday=1, Sunday=7）
  DateTime _mondayOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  bool _canGoForwardMonth() {
    final now = DateTime.now();
    return _selectedMonth.year < now.year ||
        (_selectedMonth.year == now.year && _selectedMonth.month < now.month);
  }

  bool _canGoForwardWeek() {
    final now = DateTime.now();
    final currentWeekStart = _mondayOf(now);
    return _weekStart.isBefore(currentWeekStart);
  }

  void _goPrevMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
      _reloadTransactions();
    });
  }

  void _goNextMonth() {
    if (!_canGoForwardMonth()) return;
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
      _reloadTransactions();
    });
  }

  void _goPrevWeek() {
    setState(() {
      _weekStart = _weekStart.subtract(const Duration(days: 7));
      _reloadTransactions();
    });
  }

  void _goNextWeek() {
    if (!_canGoForwardWeek()) return;
    setState(() {
      _weekStart = _weekStart.add(const Duration(days: 7));
      _reloadTransactions();
    });
  }

  void _setYearOffset(int offset) {
    if (_yearOffset == offset) return;
    setState(() {
      _yearOffset = offset;
      _reloadTransactions();
    });
  }

  void _switchTimeRange(TimeRange range) {
    if (_timeRange == range) return;
    setState(() {
      _timeRange = range;
      _reloadTransactions();
    });
  }

  // ===== 数据加载 =====

  void _reloadTransactions() {
    final dao = ref.read(transactionDaoProvider);
    _transactionsFuture = _fetchTransactions(dao);
  }

  Future<List<Transaction>> _fetchTransactions(TransactionDao dao) async {
    switch (_timeRange) {
      case TimeRange.week:
        // 周可能跨两个月，按需获取所在月与下一个月份的数据再过滤
        final weekEnd = _weekStart.add(const Duration(days: 7));
        final startMonth = DateTime(_weekStart.year, _weekStart.month);
        final endMonth = DateTime(weekEnd.year, weekEnd.month);
        final futures = <Future<List<Transaction>>>[];
        for (var m = startMonth;
            !m.isAfter(endMonth);
            m = DateTime(m.year, m.month + 1)) {
          futures.add(dao.getByMonth(m.year, m.month));
        }
        final results = await Future.wait(futures);
        final all = <Transaction>[
          for (final list in results) ...list,
        ];
        final startMs = _weekStart.millisecondsSinceEpoch;
        final endMs = weekEnd.millisecondsSinceEpoch;
        return all
            .where(
              (t) =>
                  t.transactionDate.millisecondsSinceEpoch >= startMs &&
                  t.transactionDate.millisecondsSinceEpoch < endMs,
            )
            .toList();
      case TimeRange.month:
        return dao.getByMonth(_selectedMonth.year, _selectedMonth.month);
      case TimeRange.year:
        final year = DateTime.now().year + _yearOffset;
        final futures = List.generate(12, (i) => dao.getByMonth(year, i + 1));
        final results = await Future.wait(futures);
        return <Transaction>[
          for (final list in results) ...list,
        ];
    }
  }

  // ===== 聚合 =====

  /// 按当前时间范围聚合为各时间槽的金额序列（单位：分）
  List<int> _aggregateByTimeSlot(List<Transaction> transactions) {
    switch (_timeRange) {
      case TimeRange.week:
        final daily = List<int>.filled(7, 0);
        for (final t in transactions) {
          final diff = t.transactionDate.difference(_weekStart).inDays;
          if (diff >= 0 && diff < 7) {
            daily[diff] += t.amount;
          }
        }
        return daily;
      case TimeRange.month:
        final daysInMonth =
            DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
        final daily = List<int>.filled(daysInMonth, 0);
        for (final t in transactions) {
          if (t.transactionDate.year == _selectedMonth.year &&
              t.transactionDate.month == _selectedMonth.month) {
            final day = t.transactionDate.day;
            if (day >= 1 && day <= daysInMonth) {
              daily[day - 1] += t.amount;
            }
          }
        }
        return daily;
      case TimeRange.year:
        final year = DateTime.now().year + _yearOffset;
        final monthly = List<int>.filled(12, 0);
        for (final t in transactions) {
          if (t.transactionDate.year == year) {
            final month = t.transactionDate.month;
            if (month >= 1 && month <= 12) {
              monthly[month - 1] += t.amount;
            }
          }
        }
        return monthly;
    }
  }

  /// X 轴标签
  List<String> _getXLabels() {
    switch (_timeRange) {
      case TimeRange.week:
        return ['一', '二', '三', '四', '五', '六', '日'];
      case TimeRange.month:
        final days = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
        return List.generate(days, (i) => '${i + 1}');
      case TimeRange.year:
        return List.generate(12, (i) => '${i + 1}月');
    }
  }

  /// 按分类聚合统计
  List<Map<String, dynamic>> _aggregateByCategory(
    List<Transaction> transactions,
    TransactionType type,
  ) {
    final stats = <int, Map<String, dynamic>>{};
    for (final t in transactions) {
      if (t.type != type) continue;
      final cat = t.category;
      if (cat == null || cat.id == null) continue;
      if (stats.containsKey(cat.id)) {
        stats[cat.id]!['total_amount'] =
            (stats[cat.id]!['total_amount'] as int) + t.amount;
        stats[cat.id]!['count'] = (stats[cat.id]!['count'] as int) + 1;
      } else {
        stats[cat.id!] = {
          'id': cat.id,
          'name': cat.name,
          'icon_code': cat.iconCode,
          'color': cat.color,
          'total_amount': t.amount,
          'count': 1,
        };
      }
    }
    final result = stats.values.toList();
    result.sort(
      (a, b) =>
          (b['total_amount'] as int).compareTo(a['total_amount'] as int),
    );
    return result;
  }

  // ===== 构建页面 =====

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleSpacing: 12,
        title: Row(
          children: [
            _buildTypeSwitch(),
            const Spacer(),
            IconButton(
              icon: Icon(
                _showPieChart ? Icons.show_chart : Icons.pie_chart_outline,
              ),
              tooltip: _showPieChart ? '切换为趋势图' : '切换为饼图',
              onPressed: () {
                setState(() => _showPieChart = !_showPieChart);
              },
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildTimeRangeSelector(),
          _buildDateNavigator(),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(
            child: FutureBuilder<List<Transaction>>(
              future: _transactionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: '加载中...');
                }
                if (snapshot.hasError) {
                  return ErrorDisplay(
                    message: '加载失败: ${snapshot.error}',
                    onRetry: () => setState(_reloadTransactions),
                  );
                }
                return _buildContent(snapshot.data ?? const []);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ----- AppBar 收支切换 -----

  Widget _buildTypeSwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
      ),
      child: DropdownButton<TrendType>(
        value: _trendType,
        underline: const SizedBox(),
        icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        dropdownColor: AppColors.primary,
        items: const [
          DropdownMenuItem(value: TrendType.expense, child: Text('支出')),
          DropdownMenuItem(value: TrendType.income, child: Text('收入')),
        ],
        onChanged: (v) {
          if (v != null) {
            setState(() => _trendType = v);
          }
        },
      ),
    );
  }

  // ----- 时间范围 SegmentedButton -----

  Widget _buildTimeRangeSelector() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: SegmentedButton<TimeRange>(
        segments: const [
          ButtonSegment(value: TimeRange.week, label: Text('周')),
          ButtonSegment(value: TimeRange.month, label: Text('月')),
          ButtonSegment(value: TimeRange.year, label: Text('年')),
        ],
        selected: {_timeRange},
        onSelectionChanged: (set) => _switchTimeRange(set.first),
      ),
    );
  }

  // ----- 日期导航（周/月箭头，年显示去年/今年 Tab） -----

  Widget _buildDateNavigator() {
    switch (_timeRange) {
      case TimeRange.week:
        final weekEnd = _weekStart.add(const Duration(days: 6));
        final label = _weekStart.month == weekEnd.month
            ? '${_weekStart.year}年${_weekStart.month}月${_weekStart.day}-${weekEnd.day}日'
            : '${_weekStart.year}年${_weekStart.month}月${_weekStart.day}日 - ${weekEnd.month}月${weekEnd.day}日';
        return _buildNavArrows(
          label,
          _canGoForwardWeek(),
          _goPrevWeek,
          _goNextWeek,
        );
      case TimeRange.month:
        final label = '${_selectedMonth.year}年${_selectedMonth.month}月';
        return _buildNavArrows(
          label,
          _canGoForwardMonth(),
          _goPrevMonth,
          _goNextMonth,
        );
      case TimeRange.year:
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Row(
            children: [
              Expanded(child: _buildYearTab(-1, '去年')),
              const SizedBox(width: 8),
              Expanded(child: _buildYearTab(0, '今年')),
            ],
          ),
        );
    }
  }

  Widget _buildNavArrows(
    String label,
    bool canForward,
    VoidCallback onPrev,
    VoidCallback onNext,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: onPrev,
          ),
          Text(label, style: AppTextStyles.titleMedium),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: canForward ? onNext : null,
          ),
        ],
      ),
    );
  }

  Widget _buildYearTab(int offset, String label) {
    final selected = _yearOffset == offset;
    return GestureDetector(
      onTap: () => _setYearOffset(offset),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          border: Border.all(color: AppColors.primary),
          borderRadius: BorderRadius.circular(6),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // ----- 主体内容 -----

  Widget _buildContent(List<Transaction> transactions) {
    final values =
        _aggregateByTimeSlot(transactions.where((t) => t.type == _trendType.transactionType).toList());
    final xLabels = _getXLabels();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _buildOverviewCard(values),
        const SizedBox(height: 12),
        _buildChartCard(
          title: _showPieChart
              ? '${_trendType.label}分类占比'
              : '${_trendType.label}趋势',
          child: _showPieChart
              ? _buildPieChartView(transactions)
              : _buildLineChart(values, xLabels),
        ),
        const SizedBox(height: 12),
        _buildChartCard(
          title: '${_trendType.label}排行榜',
          child: _buildRankingList(transactions),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  // ----- 概览卡片 -----

  Widget _buildOverviewCard(List<int> values) {
    final total = values.fold<int>(0, (s, v) => s + v);
    final avg = values.isEmpty ? 0 : (total / values.length).round();
    final max = values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          Expanded(child: _buildOverviewItem('总${_trendType.label}', total)),
          Container(width: 1, height: 36, color: AppColors.divider),
          Expanded(child: _buildOverviewItem('平均值', avg)),
          Container(width: 1, height: 36, color: AppColors.divider),
          Expanded(child: _buildOverviewItem('最大值', max)),
        ],
      ),
    );
  }

  Widget _buildOverviewItem(String label, int amount) {
    return Column(
      children: [
        Text(label, style: AppTextStyles.bodySmall),
        const SizedBox(height: 4),
        Text(
          '¥${_formatAmount(amount)}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // ----- 折线图 -----

  Widget _buildLineChart(List<int> values, List<String> xLabels) {
    if (values.isEmpty) {
      return const SizedBox(
        height: 240,
        child: EmptyState(
          icon: Icons.show_chart,
          title: '暂无数据',
          subtitle: '当前时间范围暂无该类型交易记录',
        ),
      );
    }

    final maxYValue = values.fold<int>(0, (a, b) => a > b ? a : b);
    final niceMaxY = _niceMax(maxYValue / 100);
    final color =
        _trendType == TrendType.expense ? AppColors.expense : AppColors.income;

    final spots = <FlSpot>[];
    for (var i = 0; i < values.length; i++) {
      spots.add(FlSpot(i.toDouble(), values[i] / 100));
    }

    final total = values.fold<int>(0, (s, v) => s + v);
    final avg = values.isEmpty ? 0.0 : (total / values.length) / 100;

    // 动态计算 bottom 轴 interval，避免标签重叠（最多 ~6 个）
    final labelCount = xLabels.length;
    final interval = labelCount <= 7
        ? 1.0
        : (labelCount / 6).ceil().toDouble();

    return SizedBox(
      height: 240,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: niceMaxY / 4,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: AppColors.divider,
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: niceMaxY / 4,
                getTitlesWidget: (value, meta) => Text(
                  value == 0 ? '0' : _formatAxisValue(value),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  final idx = value.round();
                  if (idx < 0 || idx >= xLabels.length) {
                    return const SizedBox();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      xLabels[idx],
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          minY: 0,
          maxY: niceMaxY,
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: avg,
                color: AppColors.primary.withValues(alpha: 0.5),
                strokeWidth: 1,
                dashArray: [4, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(right: 4, bottom: 4),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.primary,
                  ),
                  labelResolver: (_) =>
                      'avg ¥${_formatAmount((avg * 100).round())}',
                ),
              ),
            ],
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: color,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.15),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final idx = spot.spotIndex;
                  final xLabel =
                      idx >= 0 && idx < xLabels.length ? xLabels[idx] : '';
                  return LineTooltipItem(
                    '$xLabel\n¥${_formatAmount((spot.y * 100).round())}',
                    TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
        ),
      ),
    );
  }

  // ----- 饼图视图 -----

  Widget _buildPieChartView(List<Transaction> transactions) {
    final stats = _aggregateByCategory(transactions, _trendType.transactionType);
    if (stats.isEmpty) {
      return const SizedBox(
        height: 240,
        child: EmptyState(
          icon: Icons.pie_chart_outline,
          title: '暂无数据',
          subtitle: '当前时间范围暂无该类型交易记录',
        ),
      );
    }

    final total = stats.fold<int>(0, (s, v) => s + (v['total_amount'] as int));
    final sections = stats.take(8).map((stat) {
      final c = Color(stat['color'] as int);
      final value = (stat['total_amount'] as int).toDouble();
      final percentage = total > 0 ? value / total : 0.0;
      return PieChartSectionData(
        color: c,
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

    return SizedBox(
      height: 240,
      child: PieChart(
        PieChartData(
          sections: sections,
          sectionsSpace: 2,
          centerSpaceRadius: 50,
          startDegreeOffset: -90,
        ),
      ),
    );
  }

  // ----- 排行榜 -----

  Widget _buildRankingList(List<Transaction> transactions) {
    final stats = _aggregateByCategory(transactions, _trendType.transactionType);
    if (stats.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: EmptyState(
          icon: Icons.list_alt,
          title: '暂无数据',
          subtitle: '当前时间范围暂无该类型交易记录',
        ),
      );
    }

    final total = stats.fold<int>(0, (s, v) => s + (v['total_amount'] as int));
    final maxAmount = stats.first['total_amount'] as int;

    return Column(
      children: stats
          .map((s) => _buildRankingItem(s, total, maxAmount))
          .toList(),
    );
  }

  Widget _buildRankingItem(Map<String, dynamic> stat, int total, int maxAmount) {
    final name = stat['name'] as String;
    final amount = stat['total_amount'] as int;
    final color = Color(stat['color'] as int);
    final iconCode = stat['icon_code'] as String;
    final iconData = _iconMap[iconCode] ?? Icons.circle;
    final percentage = total > 0 ? amount / total : 0.0;
    final progress = maxAmount > 0 ? amount / maxAmount : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          SizedBox(width: 56, child: Text(name, style: AppTextStyles.bodyMedium)),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: color.withValues(alpha: 0.1),
                color: color,
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 44,
            child: Text(
              '${(percentage * 100).toStringAsFixed(1)}%',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 72,
            child: Text(
              '¥${_formatAmount(amount)}',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  // ===== 通用辅助 =====

  Widget _buildChartCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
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
          child,
        ],
      ),
    );
  }

  /// 计算美观的Y轴最大值（向上取整到常用刻度）
  double _niceMax(double value) {
    if (value <= 0) return 100;
    if (value <= 10) return 10;
    if (value <= 20) return 20;
    if (value <= 50) return 50;
    if (value <= 100) return 100;
    if (value <= 200) return 200;
    if (value <= 500) return 500;
    if (value <= 1000) return 1000;
    if (value <= 2000) return 2000;
    if (value <= 5000) return 5000;
    return (value / 1000).ceil() * 1000;
  }

  /// 格式化Y轴数值（大数缩短显示，如 1.5k）
  String _formatAxisValue(double value) {
    if (value >= 1000) {
      final k = value / 1000;
      return '${k == k.roundToDouble() ? k.toInt().toString() : k.toStringAsFixed(1)}k';
    }
    return value.toInt().toString();
  }

  /// 格式化金额（分→元）
  String _formatAmount(int fen) {
    final yuan = fen / 100;
    if (yuan == yuan.roundToDouble()) {
      return yuan.toInt().toString();
    }
    return yuan.toStringAsFixed(2);
  }
}
