import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' hide Transaction;

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';
import 'package:bookkeeper/core/utils/csv_utils.dart';
import 'package:bookkeeper/models/transaction.dart' hide MoneyUtils;
import 'package:bookkeeper/providers/transaction_provider.dart';

/// 导出范围
enum ExportRange { thisMonth, all }

/// 导出格式
enum ExportFormat { csv, text }

/// 数据导出页面
///
/// 支持选择导出范围（本月/全部）、导出格式（CSV/文本），
/// 预览前10条数据，并将结果写入文件 + 复制到剪贴板。
class ExportPage extends ConsumerStatefulWidget {
  const ExportPage({super.key});

  @override
  ConsumerState<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends ConsumerState<ExportPage> {
  ExportRange _range = ExportRange.thisMonth;
  ExportFormat _format = ExportFormat.csv;

  List<Transaction> _allTransactions = const [];
  List<Transaction> _monthTransactions = const [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final dao = ref.read(transactionDaoProvider);
      final all = await dao.getAll();

      // 本月数据：从已加载的 transactionsProvider 取，避免重复查询
      final monthState = ref.read(transactionsProvider).valueOrNull;
      final month = monthState?.transactions ??
          await dao.getByMonth(DateTime.now().year, DateTime.now().month);

      if (!mounted) return;
      setState(() {
        _allTransactions = all;
        _monthTransactions = month;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  List<Transaction> get _selectedTransactions =>
      _range == ExportRange.thisMonth ? _monthTransactions : _allTransactions;

  String get _previewContent {
    final list = _selectedTransactions.take(10).toList();
    if (list.isEmpty) return '（暂无数据）';
    return _format == ExportFormat.csv
        ? CsvUtils.transactionsToCsv(list)
        : CsvUtils.transactionsToText(list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('数据导出'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_upload_outlined),
            tooltip: '数据导入',
            onPressed: () => context.go('/import'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _buildErrorView()
              : _buildBody(),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('加载失败: $_loadError', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadData,
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _buildRangeSection(),
        const Divider(height: 32),
        _buildFormatSection(),
        const Divider(height: 32),
        _buildPreviewSection(),
        const SizedBox(height: 16),
        _buildExportButton(),
        const SizedBox(height: 24),
      ],
    );
  }

  // ==================== 导出范围 ====================

  Widget _buildRangeSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('导出范围', style: AppTextStyles.titleSmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildRangeChip(
                  '本月（${_monthTransactions.length}条）',
                  ExportRange.thisMonth,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildRangeChip(
                  '全部（${_allTransactions.length}条）',
                  ExportRange.all,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRangeChip(String label, ExportRange range) {
    final selected = _range == range;
    return GestureDetector(
      onTap: () => setState(() => _range = range),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.1) : Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // ==================== 导出格式 ====================

  Widget _buildFormatSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('导出格式', style: AppTextStyles.titleSmall),
          const SizedBox(height: 8),
          RadioListTile<ExportFormat>(
            value: ExportFormat.csv,
            groupValue: _format,
            onChanged: (v) => setState(() => _format = v!),
            title: const Text('CSV（推荐）'),
            subtitle: const Text('可用Excel打开，便于二次处理'),
            activeColor: AppColors.primary,
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          RadioListTile<ExportFormat>(
            value: ExportFormat.text,
            groupValue: _format,
            onChanged: (v) => setState(() => _format = v!),
            title: const Text('文本'),
            subtitle: const Text('便于阅读和直接分享'),
            activeColor: AppColors.primary,
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  // ==================== 预览区域 ====================

  Widget _buildPreviewSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('预览（前10条）', style: AppTextStyles.titleSmall),
              Text(
                '共 ${_selectedTransactions.length} 条',
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 280),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.divider),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                _previewContent,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 导出按钮 ====================

  Widget _buildExportButton() {
    final disabled = _selectedTransactions.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: FilledButton.icon(
        onPressed: disabled ? null : _onExport,
        icon: const Icon(Icons.ios_share),
        label: const Text('导出并分享'),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _onExport() async {
    final transactions = _selectedTransactions;
    if (transactions.isEmpty) return;

    final content = _format == ExportFormat.csv
        ? CsvUtils.transactionsToCsv(transactions)
        : CsvUtils.transactionsToText(transactions);

    final ext = _format == ExportFormat.csv ? 'csv' : 'txt';
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final fileName = 'bookkeeper_export_$stamp.$ext';

    String? filePath;
    String? errorMsg;

    try {
      // 使用 sqflite 的 getDatabasesPath 获取可写目录（无需额外依赖）
      final dirPath = await getDatabasesPath();
      final file = File(p.join(dirPath, fileName));
      await file.writeAsString(content);
      filePath = file.path;
    } catch (e) {
      errorMsg = e.toString();
    }

    // 同时复制到剪贴板（确保至少有一种方式可用）
    try {
      await Clipboard.setData(ClipboardData(text: content));
    } catch (_) {
      // 剪贴板失败不影响流程
    }

    if (!mounted) return;
    _showExportResult(filePath, errorMsg, transactions.length);
  }

  void _showExportResult(String? filePath, String? errorMsg, int count) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        final success = filePath != null;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      success ? Icons.check_circle : Icons.error_outline,
                      color: success ? AppColors.income : AppColors.expense,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        success ? '导出成功（$count 条）' : '导出失败',
                        style: AppTextStyles.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (filePath != null) ...[
                  const Text('文件已保存到：', style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      filePath,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '内容已同步复制到剪贴板，可粘贴到微信、邮件等应用。',
                    style: AppTextStyles.bodySmall,
                  ),
                ] else if (errorMsg != null) ...[
                  Text(
                    '写入文件失败：$errorMsg',
                    style: TextStyle(color: AppColors.expense, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '数据已复制到剪贴板，可粘贴到任意应用保存。',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (filePath != null) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: filePath),
                            );
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('路径已复制')),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('复制路径'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        child: const Text('完成'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
