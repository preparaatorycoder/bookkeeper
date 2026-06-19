import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:bookkeeper/core/database/dao/transaction_dao.dart';
import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/models/transaction.dart';
import 'package:bookkeeper/providers/transaction_provider.dart';
import 'package:bookkeeper/widgets/common/common_widgets.dart';
import 'package:bookkeeper/widgets/transaction/transaction_list_tile.dart';

/// 搜索页：按备注/分类/金额搜索交易，支持类型与时间范围过滤
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();

  // 过滤条件
  _TypeFilter _typeFilter = _TypeFilter.all;
  _TimeFilter _timeFilter = _TimeFilter.thisMonth;

  // 搜索结果
  List<Transaction>? _results;
  bool _searching = false;
  String _currentKeyword = '';

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // 进入页面自动聚焦
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
    // 监听输入，触发 debounce 搜索
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final keyword = _searchController.text;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runSearch(keyword);
    });
  }

  Future<void> _runSearch(String keyword) async {
    final trimmed = keyword.trim();
    setState(() {
      _currentKeyword = trimmed;
      if (trimmed.isEmpty) {
        _results = null;
        _searching = false;
      } else {
        _searching = true;
      }
    });

    if (trimmed.isEmpty) return;

    final dao = ref.read(transactionDaoProvider);
    final now = DateTime.now();

    DateTime? startDate;
    DateTime? endDate;
    switch (_timeFilter) {
      case _TimeFilter.thisMonth:
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month + 1, 1);
        break;
      case _TimeFilter.lastThreeMonths:
        startDate = DateTime(now.year, now.month - 2, 1);
        endDate = DateTime(now.year, now.month + 1, 1);
        break;
      case _TimeFilter.all:
        startDate = null;
        endDate = null;
        break;
    }

    TransactionType? type;
    switch (_typeFilter) {
      case _TypeFilter.all:
        type = null;
        break;
      case _TypeFilter.expense:
        type = TransactionType.expense;
        break;
      case _TypeFilter.income:
        type = TransactionType.income;
        break;
    }

    final results = await dao.search(
      keyword: trimmed,
      type: type,
      startDate: startDate,
      endDate: endDate,
    );

    if (!mounted) return;
    setState(() {
      _results = results;
      _searching = false;
    });
  }

  void _changeTypeFilter(_TypeFilter filter) {
    if (_typeFilter == filter) return;
    setState(() => _typeFilter = filter);
    _runSearch(_searchController.text);
  }

  void _changeTimeFilter(_TimeFilter filter) {
    if (_timeFilter == filter) return;
    setState(() => _timeFilter = filter);
    _runSearch(_searchController.text);
  }

  void _clearKeyword() {
    _searchController.clear();
    _runSearch('');
  }

  void _openEdit(Transaction t) {
    if (t.id == null) return;
    context.go('/record?editId=${t.id}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('搜索'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
      body: Column(
        children: [
          _buildSearchField(),
          _buildFilterRow(),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  /// 搜索框
  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _searchController,
        focusNode: _focusNode,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: '搜索备注/分类/金额...',
          hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: _clearKeyword,
                )
              : null,
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  /// 类型 + 时间过滤行
  Widget _buildFilterRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              const Text('筛选：', style: AppTextStyles.bodySmall),
              const SizedBox(width: 4),
              _buildFilterChips(
                _TypeFilter.values,
                _typeFilter,
                (t) => t.label,
                _changeTypeFilter,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Text('时间：', style: AppTextStyles.bodySmall),
              const SizedBox(width: 4),
              _buildFilterChips(
                _TimeFilter.values,
                _timeFilter,
                (t) => t.label,
                _changeTimeFilter,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips<T>(
    List<T> values,
    T selected,
    String Function(T) label,
    void Function(T) onSelected,
  ) {
    return Expanded(
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: values.map((v) {
          final isSelected = v == selected;
          return GestureDetector(
            onTap: () => onSelected(v),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                label(v),
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 主体内容
  Widget _buildBody() {
    if (_currentKeyword.isEmpty) {
      return const EmptyState(
        icon: Icons.search,
        title: '搜索你的记账记录',
        subtitle: '输入备注、分类名或金额快速查找',
      );
    }

    if (_searching) {
      return const LoadingWidget(message: '搜索中...');
    }

    final results = _results ?? const [];

    if (results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: '未找到相关记录',
        subtitle: '尝试更换关键字或调整筛选条件',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            '搜索结果（共 ${results.length} 条）',
            style: AppTextStyles.bodySmall,
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: results.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 68),
            itemBuilder: (context, index) {
              final t = results[index];
              return TransactionListTile(
                transaction: t,
                onTap: () => _openEdit(t),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 类型过滤
enum _TypeFilter {
  all('全部'),
  expense('支出'),
  income('收入');

  const _TypeFilter(this.label);
  final String label;
}

/// 时间过滤
enum _TimeFilter {
  thisMonth('本月'),
  lastThreeMonths('近三月'),
  all('全部');

  const _TimeFilter(this.label);
  final String label;
}
