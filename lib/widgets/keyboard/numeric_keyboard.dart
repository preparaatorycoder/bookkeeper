import 'package:flutter/material.dart';
import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';

/// 自定义数字键盘控件
/// 4列 x 4行 布局，参照主流记账App设计
class NumericKeyboard extends StatefulWidget {
  /// 金额变化回调
  final ValueChanged<String> onChanged;

  /// 键盘模式：支出/收入，影响背景色和完成按钮色
  final bool isIncome;

  /// 完成按钮回调（替代原来的确认记账）
  final VoidCallback? onDone;

  /// 日期按钮回调
  final VoidCallback? onDateTap;

  /// 最大整数位数
  final int maxIntDigits;

  /// 最大小数位数
  final int maxDecimalDigits;

  const NumericKeyboard({
    super.key,
    required this.onChanged,
    this.isIncome = false,
    this.onDone,
    this.onDateTap,
    this.maxIntDigits = 6,
    this.maxDecimalDigits = 2,
  });

  @override
  State<NumericKeyboard> createState() => NumericKeyboardState();
}

/// 暴露 State 类，以便外部通过 GlobalKey 访问
class NumericKeyboardState extends State<NumericKeyboard> {
  String _amountStr = '0';
  bool _hasDecimalPoint = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isIncome
        ? AppColors.keyboardBgIncome
        : AppColors.keyboardBgExpense;
    final doneColor =
        widget.isIncome ? AppColors.income : AppColors.expense;

    return Container(
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 第1行: 7 8 9 日期
          _buildRow([
            _KeyData('7', _KeyType.digit),
            _KeyData('8', _KeyType.digit),
            _KeyData('9', _KeyType.digit),
            _KeyData('今天', _KeyType.date),
          ]),
          const SizedBox(height: 6),
          // 第2行: 4 5 6 +
          _buildRow([
            _KeyData('4', _KeyType.digit),
            _KeyData('5', _KeyType.digit),
            _KeyData('6', _KeyType.digit),
            _KeyData('+', _KeyType.op),
          ]),
          const SizedBox(height: 6),
          // 第3行: 1 2 3 -
          _buildRow([
            _KeyData('1', _KeyType.digit),
            _KeyData('2', _KeyType.digit),
            _KeyData('3', _KeyType.digit),
            _KeyData('-', _KeyType.op),
          ]),
          const SizedBox(height: 6),
          // 第4行: . 0 ⌫ 完成
          _buildRow([
            _KeyData('.', _KeyType.dot),
            _KeyData('0', _KeyType.digit),
            _KeyData('⌫', _KeyType.delete),
            _KeyData('完成', _KeyType.done, accentColor: doneColor),
          ], isLastRow: true),
        ],
      ),
    );
  }

  Widget _buildRow(List<_KeyData> keys, {bool isLastRow = false}) {
    return Row(
      children: keys.map((key) => _buildKey(key, isLastRow: isLastRow)).toList(),
    );
  }

  Widget _buildKey(_KeyData key, {bool isLastRow = false}) {
    final isDelete = key.type == _KeyType.delete;
    final isDone = key.type == _KeyType.done;
    final isDate = key.type == _KeyType.date;
    final isOp = key.type == _KeyType.op;
    final isDot = key.type == _KeyType.dot;

    // 完成按钮更高更醒目
    final keyHeight = isDone ? 64.0 : 52.0;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: isDone
              ? (key.accentColor ?? AppColors.expense)
              : AppColors.keyboardKeyBg,
          borderRadius: BorderRadius.circular(isDone ? 12 : 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(isDone ? 12 : 10),
            onTap: () => _onKeyPress(key),
            splashColor: AppColors.keyboardKeyPress,
            child: Container(
              height: keyHeight,
              alignment: Alignment.center,
              child: isDelete
                  ? Icon(Icons.backspace_outlined,
                      size: 22,
                      color: AppColors.textSecondary)
                  : isDate
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.calendar_today,
                                size: 16, color: AppColors.textSecondary),
                            SizedBox(width: 3),
                            Text('今天',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                          ],
                        )
                  : isOp
                      ? Text(key.label,
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary))
                      : Text(
                          key.label,
                          style: TextStyle(
                            fontSize: isDone ? 16 : 22,
                            fontWeight:
                                isDone ? FontWeight.w600 : FontWeight.w400,
                            color: isDone ? Colors.white : Colors.black87,
                          ),
                        ),
            ),
          ),
        ),
      ),
    );
  }

  void _onKeyPress(_KeyData key) {
    switch (key.type) {
      case _KeyType.digit:
        _onDigit(key.label);
        break;
      case _KeyType.dot:
        _onDecimalPoint();
        break;
      case _KeyType.delete:
        _onBackspace();
        break;
      case _KeyType.done:
        widget.onDone?.call();
        break;
      case _KeyType.date:
        widget.onDateTap?.call();
        break;
      case _KeyType.op:
        // +/- 暂不处理（预留功能）
        break;
    }
  }

  void _onDigit(String digit) {
    if (_amountStr == '0' && !_hasDecimalPoint) {
      _amountStr = digit;
    } else {
      final parts = _amountStr.split('.');
      if (_hasDecimalPoint) {
        if (parts.length > 1 && parts[1].length >= widget.maxDecimalDigits) {
          return;
        }
      } else {
        if (parts[0].length >= widget.maxIntDigits) {
          return;
        }
      }
      _amountStr += digit;
    }
    widget.onChanged(_amountStr);
  }

  void _onDecimalPoint() {
    if (_hasDecimalPoint) return;
    _hasDecimalPoint = true;
    if (_amountStr == '0') {
      _amountStr = '0.';
    } else {
      _amountStr += '.';
    }
    widget.onChanged(_amountStr);
  }

  void _onBackspace() {
    if (_amountStr.length <= 1) {
      _amountStr = '0';
      _hasDecimalPoint = false;
    } else {
      final removed = _amountStr[_amountStr.length - 1];
      if (removed == '.') {
        _hasDecimalPoint = false;
      }
      _amountStr = _amountStr.substring(0, _amountStr.length - 1);
    }
    widget.onChanged(_amountStr);
  }

  /// 重置金额
  void reset() {
    setState(() {
      _amountStr = '0';
      _hasDecimalPoint = false;
    });
    widget.onChanged(_amountStr);
  }

  /// 获取当前金额（分）
  int get currentAmountFen {
    final yuan = double.tryParse(_amountStr) ?? 0;
    return (yuan * 100).round();
  }

  /// 外部设置金额（用于快捷金额按钮）
  void setAmount(String amount) {
    setState(() {
      _amountStr = amount;
      _hasDecimalPoint = amount.contains('.');
    });
    widget.onChanged(_amountStr);
  }
}

enum _KeyType { digit, dot, delete, done, date, op }

class _KeyData {
  final String label;
  final _KeyType type;
  final Color? accentColor;

  const _KeyData(this.label, this.type, {this.accentColor});
}
