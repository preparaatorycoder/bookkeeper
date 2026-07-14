import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/models/gold_asset.dart';
import 'package:bookkeeper/providers/gold_provider.dart';
import 'package:bookkeeper/widgets/gold/gold_chart.dart';
import 'package:bookkeeper/widgets/gold/add_gold_sheet.dart';

class GoldSection extends ConsumerStatefulWidget {
  const GoldSection({super.key});

  @override
  ConsumerState<GoldSection> createState() => _GoldSectionState();
}

class _GoldSectionState extends ConsumerState<GoldSection> {
  late double _w; // 屏幕宽度
  late double _scale; // 宽度缩放系数（基准 360dp）
  late double _hPad; // 水平内边距
  late double _chartH; // 走势图高度
  late bool _isWide; // 宽屏（>= 390dp）

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _w = MediaQuery.of(context).size.width;
    _scale = (_w / 360).clamp(0.85, 1.15);
    _hPad = (_w * 0.044).clamp(14.0, 20.0);
    _chartH = (MediaQuery.of(context).size.height * 0.22).clamp(150.0, 200.0);
    _isWide = _w >= 390;
  }

  double _fs(double base) => base * _scale;

  @override
  Widget build(BuildContext context) {
    final priceState = ref.watch(goldPriceProvider);
    final assetsAsync = ref.watch(goldAssetsProvider);

    return Container(
      margin: EdgeInsets.fromLTRB(_hPad, 8, _hPad, 0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF8E1), Color(0xFFFFFDE7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6C560), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(priceState),
          if (priceState.currentPrice > 0) ...[
            const Divider(height: 1, color: Color(0xFFE6C560)),
            _buildPriceCard(priceState),
          ],
          assetsAsync.when(
            loading: () => Padding(
              padding: EdgeInsets.all(_hPad),
              child: const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFB8860B),
                  ),
                ),
              ),
            ),
            error: (e, _) => const SizedBox.shrink(),
            data: (assetsState) => ...[
              if (assetsState.assets.isNotEmpty) ...[
                const Divider(height: 1, color: Color(0xFFE6C560)),
                _buildPortfolioSummary(priceState, assetsState),
              ],
              const Divider(height: 1, color: Color(0xFFE6C560)),
              if (priceState.priceHistory.isNotEmpty)
                _buildChartSection(priceState),
              const Divider(height: 1, color: Color(0xFFE6C560)),
              _buildAssetList(assetsState, priceState),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(GoldPriceState priceState) {
    return Padding(
      padding: EdgeInsets.fromLTRB(_hPad, 12, _hPad, 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFFB300)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.diamond_outlined,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 10),
          Text(
            '黄金',
            style: TextStyle(
              fontSize: _fs(16),
              fontWeight: FontWeight.w600,
              color: const Color(0xFFB8860B),
            ),
          ),
          const Spacer(),
          if (priceState.isRefreshing)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Color(0xFFB8860B),
              ),
            ),
          if (priceState.error != null)
            GestureDetector(
              onTap: () {
                ref.read(goldPriceProvider.notifier).fetchCurrentPrice();
              },
              child: const Icon(Icons.refresh, size: 18, color: Colors.grey),
            ),
        ],
      ),
    );
  }

  Widget _buildPriceCard(GoldPriceState priceState) {
    final priceYuan = priceState.currentPrice / 100;
    final changeYuan = priceState.change / 100;
    final changeColor = priceState.isUp
        ? AppColors.income
        : priceState.isDown
            ? AppColors.expense
            : AppColors.textSecondary;

    final arrow = priceState.isUp
        ? Icons.arrow_drop_up
        : priceState.isDown
            ? Icons.arrow_drop_down
            : Icons.remove;

    return Padding(
      padding: EdgeInsets.all(_hPad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '实时金价',
            style: TextStyle(fontSize: _fs(13), color: const Color(0xFF8D6E1F)),
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '¥${priceYuan.toStringAsFixed(2)}/克',
                style: TextStyle(
                  fontSize: _isWide ? 24 : 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFB8860B),
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(arrow, size: 16, color: changeColor),
                  Text(
                    '${priceState.changePercent >= 0 ? '+' : ''}'
                    '${priceState.changePercent.toStringAsFixed(2)}% '
                    '(${changeYuan >= 0 ? '+' : ''}¥${changeYuan.toStringAsFixed(2)})',
                    style: TextStyle(fontSize: _fs(12), color: changeColor),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioSummary(
      GoldPriceState priceState, GoldAssetsState assetsState) {
    final totalWeight =
        assetsState.assets.fold<int>(0, (sum, a) => sum + a.weight);
    final totalCost =
        assetsState.assets.fold<int>(0, (sum, a) => sum + a.totalCost);
    final totalValue = assetsState.assets.fold<int>(
        0, (sum, a) => sum + a.currentValue(priceState.currentPrice));
    final totalProfit = totalValue - totalCost;
    final profitRate =
        totalCost == 0 ? 0.0 : totalProfit / totalCost * 100;

    final profitColor =
        totalProfit >= 0 ? AppColors.income : AppColors.expense;

    return Padding(
      padding: EdgeInsets.fromLTRB(_hPad, 12, _hPad, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '持仓总览',
            style: TextStyle(
              fontSize: _fs(13),
              color: const Color(0xFF8D6E1F),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildSummaryStat(
                '总克重',
                '${(totalWeight / 100).toStringAsFixed(2)}g',
              ),
              _buildSummaryStat(
                '总市值',
                '¥${_formatFen(totalValue)}',
              ),
              _buildSummaryStat(
                '总成本',
                '¥${_formatFen(totalCost)}',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '${totalProfit >= 0 ? '+' : ''}¥${_formatFen(totalProfit.abs())}',
                style: TextStyle(
                  fontSize: _fs(14),
                  fontWeight: FontWeight.w600,
                  color: profitColor,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: profitColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${profitRate >= 0 ? '+' : ''}${profitRate.toStringAsFixed(2)}%',
                  style: TextStyle(
                    fontSize: _fs(12),
                    fontWeight: FontWeight.w600,
                    color: profitColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection(GoldPriceState priceState) {
    final notifier = ref.read(goldPriceProvider.notifier);
    final history = notifier.filteredHistory();

    if (history.length < 2) {
      return Padding(
        padding: EdgeInsets.all(_hPad),
        child: Center(
          child: Text('暂无走势数据',
              style: TextStyle(fontSize: _fs(13), color: Colors.grey)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
      child: GoldPriceChart(
        data: history,
        selectedPeriod: priceState.selectedPeriod,
        onPeriodChanged: (period) {
          ref.read(goldPriceProvider.notifier).setPeriod(period);
        },
        chartHeight: _chartH,
        scale: _scale,
      ),
    );
  }

  Widget _buildAssetList(
      GoldAssetsState assetsState, GoldPriceState priceState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_hPad, 8, _hPad, 4),
          child: Row(
            children: [
              Text(
                '我的黄金资产',
                style: TextStyle(
                  fontSize: _fs(13),
                  color: const Color(0xFF8D6E1F),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showAddSheet(null),
                icon: const Icon(Icons.add, size: 16),
                label: Text('添加', style: TextStyle(fontSize: _fs(12))),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFB8860B),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
              ),
            ],
          ),
        ),
        if (assetsState.assets.isEmpty)
          Padding(
            padding: EdgeInsets.all(_hPad),
            child: Center(
              child: GestureDetector(
                onTap: () => _showAddSheet(null),
                child: Text(
                  '还没有黄金资产，点击添加',
                  style: TextStyle(fontSize: _fs(13), color: Colors.grey),
                ),
              ),
            ),
          )
        else
          ...assetsState.assets.map(
            (asset) => _buildAssetItem(asset, priceState),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildAssetItem(GoldAsset asset, GoldPriceState priceState) {
    final profit = asset.profit(priceState.currentPrice);
    final profitRate = asset.profitRate(priceState.currentPrice);
    final profitColor = profit >= 0 ? AppColors.income : AppColors.expense;
    final textScale = _scale;

    return Dismissible(
      key: ValueKey('gold_${asset.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('删除资产'),
            content: Text('确定删除「${asset.name}」吗？此操作不可撤销。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style:
                    TextButton.styleFrom(foregroundColor: AppColors.expense),
                child: const Text('删除'),
              ),
            ],
          ),
        );
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: AppColors.expense,
        child:
            const Icon(Icons.delete_outline, color: Colors.white, size: 24),
      ),
      onDismissed: (_) {
        if (asset.id != null) {
          ref.read(goldAssetsProvider.notifier).deleteAsset(asset.id!);
        }
      },
      child: InkWell(
        onTap: () => _showAddSheet(asset),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: _hPad, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.diamond,
                  color: Color(0xFFB8860B),
                  size: 18,
                ),
              ),
              SizedBox(width: (_w * 0.028).clamp(8.0, 12.0)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asset.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: _fs(14),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      asset.formattedWeight,
                      style: TextStyle(
                        fontSize: _fs(12),
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '¥${_formatFen(asset.currentValue(priceState.currentPrice))}',
                    style: TextStyle(
                      fontSize: _fs(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${profit >= 0 ? '+' : ''}${profitRate.toStringAsFixed(1)}%',
                    style: TextStyle(fontSize: _fs(12), color: profitColor),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddSheet(GoldAsset? asset) async {
    final result = await showModalBottomSheet<GoldAsset>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => AddGoldSheet(asset: asset),
    );

    if (result == null || !mounted) return;

    final notifier = ref.read(goldAssetsProvider.notifier);
    if (asset != null) {
      await notifier.updateAsset(result);
    } else {
      await notifier.addAsset(result);
    }
  }

  Widget _buildSummaryStat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: _fs(14),
              fontWeight: FontWeight.w600,
              color: const Color(0xFF8D6E1F),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: _fs(11), color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  String _formatFen(int fen) {
    final yuan = fen / 100;
    if (yuan == yuan.roundToDouble()) {
      return yuan.toInt().toString();
    }
    return yuan.toStringAsFixed(2);
  }
}
