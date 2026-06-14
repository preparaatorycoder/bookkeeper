/// 通用工具类
library;

import 'dart:math' as math;

/// 金额工具类 - 所有金额以分存储为整数
class MoneyUtils {
  MoneyUtils._();

  /// 分转元字符串，如 12550 → "125.50"
  static String formatFen(int fen) {
    final yuan = fen / 100;
    return yuan.toStringAsFixed(2);
  }

  /// 分转元显示字符串，带千分位，如 125500 → "1,255.00"
  static String formatFenWithComma(int fen) {
    final yuan = fen / 100;
    final parts = yuan.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(intPart[i]);
    }
    return '$buffer.$decPart';
  }

  /// 元字符串转分，如 "125.50" → 12550
  static int yuanToFen(String yuanStr) {
    final cleanStr = yuanStr.replaceAll(',', '');
    final dotIndex = cleanStr.indexOf('.');
    if (dotIndex == -1) {
      return (int.tryParse(cleanStr) ?? 0) * 100;
    }

    final intPart = cleanStr.substring(0, dotIndex);
    var decPart = cleanStr.substring(dotIndex + 1);

    if (decPart.length == 1) {
      decPart = '${decPart}0';
    } else if (decPart.length > 2) {
      decPart = decPart.substring(0, 2);
    }

    final intVal = int.tryParse(intPart) ?? 0;
    final decVal = int.tryParse(decPart) ?? 0;

    return intVal * 100 + (intVal >= 0 ? decVal : -decVal);
  }

  /// 格式化为带¥符号的显示，如 ¥125.50
  static String formatWithSymbol(int fen, {bool withSign = false}) {
    final str = formatFen(fen);
    if (withSign && fen > 0) {
      return '+¥$str';
    }
    return '¥$str';
  }

  /// 计算年化收益率
  static double annualizedReturn(int currentValue, int totalCost, int holdDays) {
    if (holdDays <= 0 || totalCost <= 0) return 0;
    final totalReturn = currentValue / totalCost;
    return (math.pow(totalReturn, 365 / holdDays) - 1) * 100;
  }
}