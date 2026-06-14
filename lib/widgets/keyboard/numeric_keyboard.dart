import 'package:flutter/material.dart';
import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/core/theme/app_text_styles.dart';

/// 自定义数字键盘控件
/// 支持3秒极速记账体验
class NumericKeyboard extends StatefulWidget {
  /// 金额变化回调，参数为当前金额字符串（如 "125.50"）
  final ValueChanged<String> onChanged;

  /// 键盘模式：支出/收入，影响背景色
  final bool isIncome;

  /// 最大整数位数
  final int maxIntDigits;

  /// 最大小数位数
  final int maxDecimalDigits;

  const NumericKeyboard({
    super.key,
    required this.onChanged,
    this.isIncome = false,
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
    final bgColor =
        widget.isIncome ? AppColors.keyboardBgIncome : AppColors.keyboardBgExpense;

    return Container(
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 数字键 7-8-9
          _buildRow(['7', '8', '9']),
          // 数字键 4-5-6
          _buildRow(['4', '5', '6']),
          // 数字键 1-2-3
          _buildRow(['1', '2', '3']),
          // 小数点 - 0 - 删除
          _buildRow(['.', '0', '⌫']),
        ],
      ),
    );
  }

  Widget _buildRow(List<String> keys) {
    return Row(
      children: keys.map((key) => _buildKey(key)).toList(),
    );
  }

  Widget _buildKey(String key) {
    final isDelete = key == '⌫';
    final isDot = key == '.';

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Material(
          color: AppColors.keyboardKeyBg,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _onKeyPress(key),
            splashColor: AppColors.keyboardKeyPress,
            child: Container(
              height: 56,
              alignment: Alignment.center,
              child: isDelete
                  ? const Icon(Icons.backspace_outlined, size: 24)
                  : Text(
                      key,
                      style: AppTextStyles.keyboardDigit,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  void _onKeyPress(String key) {
    if (key == '⌫') {
      _onBackspace();
    } else if (key == '.') {
      _onDecimalPoint();
    } else {
      _onDigit(key);
    }
  }

  void _onDigit(String digit) {
    if (_amountStr == '0' && !_hasDecimalPoint) {
      // 替换前导0
      _amountStr = digit;
    } else {
      // 检查位数限制
      final parts = _amountStr.split('.');
      if (_hasDecimalPoint) {
        // 小数部分
        if (parts.length > 1 && parts[1].length >= widget.maxDecimalDigits) {
          return; // 小数位数已满
        }
      } else {
        // 整数部分
        if (parts[0].length >= widget.maxIntDigits) {
          return; // 整数位数已满
        }
      }
      _amountStr += digit;
    }
    widget.onChanged(_amountStr);
  }

  void _onDecimalPoint() {
    if (_hasDecimalPoint) return; // 已有小数点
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

  /// 获取当前金额显示字符串
  String get currentDisplay => _amountStr;

  /// 外部设置金额（用于快捷金额按钮）
  void setAmount(String amount) {
    setState(() {
      _amountStr = amount;
      _hasDecimalPoint = amount.contains('.');
    });
    widget.onChanged(_amountStr);
  }
}