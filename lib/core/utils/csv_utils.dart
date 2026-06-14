import 'package:bookkeeper/core/utils/money_utils.dart';

/// CSV工具类 - 用于数据导入导出
class CsvUtils {
  CsvUtils._();

  /// 将交易记录列表转换为CSV字符串
  static String transactionsToCsv(List<Map<String, dynamic>> transactions) {
    final buffer = StringBuffer();
    // 表头
    buffer.writeln('日期,类型,分类,金额,备注');
    // 数据行
    for (final t in transactions) {
      final date = t['date'] as String;
      final type = t['type'] as String;
      final category = t['category'] as String;
      final amount = MoneyUtils.formatFen(t['amount'] as int);
      final note = (t['note'] as String).replaceAll(',', '，'); // 避免CSV逗号冲突

      buffer.writeln('$date,$type,$category,$amount,$note');
    }
    return buffer.toString();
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
}