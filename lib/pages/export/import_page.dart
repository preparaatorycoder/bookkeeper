import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';
import 'package:bookkeeper/core/utils/csv_utils.dart';
import 'package:bookkeeper/core/utils/money_utils.dart';
import 'package:bookkeeper/models/transaction.dart' hide MoneyUtils;
import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/providers/transaction_provider.dart';
import 'package:bookkeeper/providers/category_provider.dart';

/// 数据导入页面
///
/// 支持粘贴CSV文本，解析预览，确认后写入数据库。
/// CSV格式：日期,类型,分类,金额,备注
class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  final _textController = TextEditingController();
  List<Map<String, dynamic>> _parsed = const [];
  bool _hasParsed = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _doParse() {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先粘贴CSV内容')),
      );
      return;
    }
    final result = CsvUtils.parseTransactionsCsv(text);
    setState(() {
      _parsed = result;
      _hasParsed = true;
    });

    final valid = result.where((r) => r['valid'] == true).length;
    final invalid = result.length - valid;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          invalid > 0
              ? '解析完成：$valid 条有效，$invalid 条无效'
              : '解析完成：$valid 条有效记录',
        ),
      ),
    );
  }

  Future<void> _doImport() async {
    final validRows = _parsed.where((r) => r['valid'] == true).toList();
    if (validRows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没有可导入的有效数据')),
      );
      return;
    }

    // 加载分类列表，按名称建索引
    final categories = await ref.read(categoryDaoProvider).getAll();
    final Map<String, Category> nameIndex = {};
    for (final c in categories) {
      nameIndex[c.name] = c;
    }

    final dao = ref.read(transactionDaoProvider);
    final now = DateTime.now();
    int success = 0;
    int skipped = 0;
    final errors = <String>[];

    for (final row in validRows) {
      try {
        final dateStr = row['date'] as String;
        final typeStr = row['type'] as String;
        final categoryName = row['category'] as String;
        final amountFen = row['amountFen'] as int;
        final note = row['note'] as String;

        // 解析日期：支持 yyyy-MM-dd 或 yyyy-MM-dd HH:mm
        final date = _parseDate(dateStr);
        if (date == null) {
          skipped++;
          errors.add('日期解析失败: $dateStr');
          continue;
        }

        // 解析类型
        final type = _parseType(typeStr);
        if (type == null) {
          skipped++;
          errors.add('未知类型: $typeStr');
          continue;
        }

        // 匹配分类（按名称，找不到则用同类型的第一个分类兜底）
        Category? matched = nameIndex[categoryName];
        if (matched == null) {
          // 兜底：找同类型的任意一个分类
          final sameType = categories.where(
            (c) => c.type == CategoryType.expense && type == TransactionType.expense ||
                c.type == CategoryType.income && type == TransactionType.income,
          );
          if (sameType.isEmpty) {
            skipped++;
            errors.add('分类未找到且无兜底: $categoryName');
            continue;
          }
          matched = sameType.first;
        }

        final txn = Transaction(
          amount: amountFen,
          type: type,
          categoryId: matched.id!,
          note: note,
          transactionDate: date,
          createdAt: now,
          updatedAt: now,
        );
        await dao.insert(txn);
        success++;
      } catch (e) {
        skipped++;
        errors.add('插入异常: $e');
      }
    }

    // 刷新交易列表
    ref.invalidate(transactionsProvider);

    if (!mounted) return;
    _showImportResult(success, skipped, errors);
  }

  /// 解析日期字符串
  /// 支持：yyyy-MM-dd HH:mm、yyyy-MM-dd、yyyy/MM/dd
  DateTime? _parseDate(String s) {
    final cleaned = s.trim().replaceAll('/', '-');
    try {
      if (cleaned.contains(' ')) {
        final parts = cleaned.split(' ');
        final datePart = parts[0];
        final timePart = parts.length > 1 ? parts[1] : '00:00';
        final dp = datePart.split('-');
        final tp = timePart.split(':');
        return DateTime(
          int.parse(dp[0]),
          int.parse(dp[1]),
          int.parse(dp[2]),
          int.parse(tp[0]),
          tp.length > 1 ? int.parse(tp[1]) : 0,
        );
      } else {
        final dp = cleaned.split('-');
        return DateTime(
          int.parse(dp[0]),
          int.parse(dp[1]),
          int.parse(dp[2]),
        );
      }
    } catch (_) {
      return null;
    }
  }

  /// 解析交易类型
  TransactionType? _parseType(String s) {
    final lower = s.trim();
    if (lower == '支出' || lower == 'expense') return TransactionType.expense;
    if (lower == '收入' || lower == 'income') return TransactionType.income;
    return null;
  }

  void _showImportResult(int success, int skipped, List<String> errors) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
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
                      success > 0 ? Icons.check_circle : Icons.error_outline,
                      color: success > 0 ? AppColors.income : AppColors.expense,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Text('导入完成', style: AppTextStyles.titleMedium),
                  ],
                ),
                const SizedBox(height: 16),
                Text('成功导入：$success 条', style: AppTextStyles.bodyMedium),
                if (skipped > 0) ...[
                  const SizedBox(height: 4),
                  Text('跳过：$skipped 条', style: AppTextStyles.bodyMedium),
                ],
                if (errors.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('错误详情（最多显示5条）：',
                      style: AppTextStyles.bodySmall),
                  const SizedBox(height: 4),
                  ...errors.take(5).map((e) => Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '· $e',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.expense,
                          ),
                        ),
                      )),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      // 导入成功后返回上一页
                      if (success > 0) context.pop();
                    },
                    child: const Text('完成'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('数据导入'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_outlined),
            tooltip: '数据导出',
            onPressed: () => context.go('/export'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _buildHintSection(),
          const SizedBox(height: 8),
          _buildInputSection(),
          const SizedBox(height: 16),
          _buildParseButton(),
          if (_hasParsed) ...[
            const SizedBox(height: 16),
            _buildPreviewSection(),
            const SizedBox(height: 16),
            _buildImportButton(),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ==================== 说明区 ====================

  Widget _buildHintSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  '支持导入CSV格式的记账数据',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 4),
                Text(
                  '格式：日期,类型,分类,金额,备注\n'
                  '示例：2025-06-19 12:30,支出,餐饮,38.50,午餐',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 输入区 ====================

  Widget _buildInputSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('粘贴CSV内容', style: AppTextStyles.titleSmall),
              TextButton.icon(
                onPressed: _pasteFromClipboard,
                icon: const Icon(Icons.content_paste, size: 18),
                label: const Text('从剪贴板粘贴'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.divider),
            ),
            child: TextField(
              controller: _textController,
              maxLines: 8,
              minLines: 4,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                height: 1.5,
              ),
              decoration: const InputDecoration(
                hintText: '在此粘贴CSV内容...\n日期,类型,分类,金额,备注\n2025-06-19 12:30,支出,餐饮,38.50,午餐',
                hintStyle: TextStyle(fontSize: 12),
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData('text/plain');
    if (data?.text != null && data!.text!.isNotEmpty) {
      _textController.text = data.text!;
      _doParse();
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('剪贴板为空')),
      );
    }
  }

  // ==================== 解析按钮 ====================

  Widget _buildParseButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: OutlinedButton.icon(
        onPressed: _doParse,
        icon: const Icon(Icons.sync),
        label: const Text('解析预览'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // ==================== 预览区 ====================

  Widget _buildPreviewSection() {
    final validCount = _parsed.where((r) => r['valid'] == true).length;
    final invalidCount = _parsed.length - validCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('解析预览', style: AppTextStyles.titleSmall),
              Text(
                '共 ${_parsed.length} 行  ·  有效 $validCount  ·  无效 $invalidCount',
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 320),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.divider),
            ),
            child: _parsed.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('未解析到有效数据', style: AppTextStyles.bodySmall),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _parsed.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 12),
                    itemBuilder: (context, index) {
                      final row = _parsed[index];
                      final valid = row['valid'] == true;
                      return _buildPreviewRow(row, valid, index);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewRow(Map<String, dynamic> row, bool valid, int index) {
    final amountFen = row['amountFen'] as int? ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(
            valid ? Icons.check_circle : Icons.error,
            size: 16,
            color: valid ? AppColors.income : AppColors.expense,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: valid
                ? Text(
                    '${row['date']}  ${row['type']}  ${row['category']}  '
                    '¥${MoneyUtils.formatFen(amountFen)}  ${row['note']}',
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                  )
                : Text(
                    '第${index + 1}行: ${row['error']}',
                    style: TextStyle(fontSize: 12, color: AppColors.expense),
                  ),
          ),
        ],
      ),
    );
  }

  // ==================== 导入按钮 ====================

  Widget _buildImportButton() {
    final validCount = _parsed.where((r) => r['valid'] == true).length;
    final disabled = validCount == 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: FilledButton.icon(
        onPressed: disabled ? null : _doImport,
        icon: const Icon(Icons.check),
        label: Text(disabled ? '无有效数据' : '确认导入（$validCount 条）'),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
