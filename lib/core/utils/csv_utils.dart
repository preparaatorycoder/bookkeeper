import 'package:bookkeeper/core/utils/money_utils.dart';
import 'package:bookkeeper/models/transaction.dart' hide MoneyUtils;
import 'package:bookkeeper/models/enums.dart';

/// CSV工具类 - 用于数据导入导出
class CsvUtils {
  CsvUtils._();

  /// 将交易记录列表转换为CSV字符串
  ///
  /// CSV格式：日期,类型,分类,金额,备注
  /// - 日期：yyyy-MM-dd HH:mm
  /// - 类型：支出/收入
  /// - 分类：分类名称
  /// - 金额：元（保留2位小数）
  /// - 备注：原样输出，逗号替换为全角逗号避免冲突
  static String transactionsToCsv(List<Transaction> transactions) {
    final buffer = StringBuffer();
    // 表头
    buffer.writeln('日期,类型,分类,金额,备注');
    // 数据行
    for (final t in transactions) {
      final date = _formatDateTime(t.transactionDate);
      final type = t.type.label;
      final category = (t.category?.name ?? '').replaceAll(',', '，');
      final amount = MoneyUtils.formatFen(t.amount);
      final note = t.note.replaceAll(',', '，').replaceAll('\n', ' ');

      buffer.writeln('$date,$type,$category,$amount,$note');
    }
    return buffer.toString();
  }

  /// 将交易记录列表转换为纯文本摘要（便于阅读）
  static String transactionsToText(List<Transaction> transactions) {
    final buffer = StringBuffer();
    buffer.writeln('记账数据导出（共 ${transactions.length} 条）');
    buffer.writeln('导出时间：${_formatDateTime(DateTime.now())}');
    buffer.writeln('----------------------------------------');

    var totalExpense = 0;
    var totalIncome = 0;
    for (final t in transactions) {
      final prefix = t.type == TransactionType.expense ? '-' : '+';
      buffer.writeln(
        '${_formatDateTime(t.transactionDate)}  $prefix${MoneyUtils.formatFen(t.amount)}元'
        '  [${t.category?.name ?? '未分类'}]'
        '${t.note.isNotEmpty ? '  ${t.note}' : ''}',
      );
      if (t.type == TransactionType.expense) {
        totalExpense += t.amount;
      } else if (t.type == TransactionType.income) {
        totalIncome += t.amount;
      }
    }

    buffer.writeln('----------------------------------------');
    buffer.writeln(
      '支出合计：${MoneyUtils.formatFen(totalExpense)}元  '
      '收入合计：${MoneyUtils.formatFen(totalIncome)}元  '
      '结余：${MoneyUtils.formatFen(totalIncome - totalExpense)}元',
    );
    return buffer.toString();
  }

  /// 解析CSV文本为交易记录预览数据
  ///
  /// 输入CSV格式：日期,类型,分类,金额,备注
  /// 返回字段：date(String), type(String), category(String),
  ///          amountFen(int), note(String), valid(bool), error(String?)
  static List<Map<String, dynamic>> parseTransactionsCsv(String csvContent) {
    final lines = csvContent.split('\n');
    if (lines.isEmpty) return [];

    final results = <Map<String, dynamic>>[];
    // 跳过表头（若第一行包含"日期"则视为表头）
    int startIndex = 0;
    if (lines.first.trim().contains('日期') || lines.first.trim().contains('date')) {
      startIndex = 1;
    }

    for (int i = startIndex; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      final fields = _splitCsvLine(line);
      if (fields.length < 4) {
        results.add({
          'date': '',
          'type': '',
          'category': '',
          'amountFen': 0,
          'note': '',
          'valid': false,
          'error': '字段不足（至少需要4个）',
        });
        continue;
      }

      try {
        final dateStr = fields[0].trim();
        final typeStr = fields[1].trim();
        final categoryStr = fields[2].trim();
        final amountStr = fields[3].trim();
        final noteStr = fields.length > 4 ? fields[4].trim() : '';

        // 解析金额（元→分）
        final amountYuan = double.tryParse(amountStr);
        if (amountYuan == null) {
          results.add({
            'date': dateStr,
            'type': typeStr,
            'category': categoryStr,
            'amountFen': 0,
            'note': noteStr,
            'valid': false,
            'error': '金额格式错误: $amountStr',
          });
          continue;
        }
        final amountFen = (amountYuan * 100).round();

        results.add({
          'date': dateStr,
          'type': typeStr,
          'category': categoryStr,
          'amountFen': amountFen,
          'note': noteStr,
          'valid': true,
          'error': null,
        });
      } catch (e) {
        results.add({
          'date': '',
          'type': '',
          'category': '',
          'amountFen': 0,
          'note': '',
          'valid': false,
          'error': '解析异常: $e',
        });
      }
    }

    return results;
  }

  /// 解析CSV文件为投资交易记录列表
  /// CSV格式：日期,类型,代码,名称,金额,单价,数量,手续费
  static List<Map<String, dynamic>> parseInvestmentCsv(String csvContent) {
    final lines = csvContent.split('\n');
    if (lines.isEmpty) return [];

    final results = <Map<String, dynamic>>[];
    // 跳过表头
    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      final fields = line.split(',');
      if (fields.length < 5) continue;

      try {
        results.add({
          'date': fields[0].trim(),
          'type': fields[1].trim(),
          'code': fields.length > 2 ? fields[2].trim() : '',
          'name': fields.length > 3 ? fields[3].trim() : '',
          'amount': double.tryParse(fields[4].trim()) ?? 0,
          'price': fields.length > 5 ? double.tryParse(fields[5].trim()) ?? 0 : 0,
          'quantity': fields.length > 6 ? int.tryParse(fields[6].trim()) ?? 0 : 0,
          'fee': fields.length > 7 ? double.tryParse(fields[7].trim()) ?? 0 : 0,
        });
      } catch (_) {
        // 跳过解析失败的行
        continue;
      }
    }

    return results;
  }

  // ==================== 内部工具 ====================

  /// 格式化日期时间为 yyyy-MM-dd HH:mm
  static String _formatDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }

  /// 简单CSV行分割（支持双引号包裹的字段）
  static List<String> _splitCsvLine(String line) {
    final result = <String>[];
    var current = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ',' && !inQuotes) {
        result.add(current.toString());
        current = StringBuffer();
      } else {
        current.write(ch);
      }
    }
    result.add(current.toString());
    return result;
  }
}
