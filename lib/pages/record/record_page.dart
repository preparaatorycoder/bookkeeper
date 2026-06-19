import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/models/category.dart';
import 'package:bookkeeper/models/enums.dart';
import 'package:bookkeeper/models/transaction.dart';
import 'package:bookkeeper/providers/category_provider.dart';
import 'package:bookkeeper/providers/transaction_provider.dart';
import 'package:bookkeeper/widgets/common/common_widgets.dart';
import 'package:bookkeeper/widgets/keyboard/numeric_keyboard.dart';
import 'package:bookkeeper/widgets/category/category_grid.dart';

/// 极速记账页面 —— 核心页面
/// 设计目标：3秒内完成一笔记录
class RecordPage extends ConsumerStatefulWidget {
  const RecordPage({super.key});

  @override
  ConsumerState<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends ConsumerState<RecordPage>
    with TickerProviderStateMixin {
  // 记账类型：支出/收入
  CategoryType _type = CategoryType.expense;
  // 当前选中的分类
  Category? _selectedCategory;
  // 当前金额字符串
  String _amountStr = '0';
  // 备注文本
  final _noteController = TextEditingController();
  // 日期选择
  DateTime _selectedDate = DateTime.now();
  // 键盘Key（用于重置）
  final _keyboardKey = GlobalKey<NumericKeyboardState>();

  // 动画控制器
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;
  late final AnimationController _saveAnimController;

  // 快捷金额预设
  static const List<int> _quickAmounts = [10, 20, 50, 100, 200];

  // 常用Emoji
  static const List<String> _commonEmojis = [
    '😊', '🎂', '🏠', '🚗', '🛒', '🍽️',
    '🎮', '📱', '💻', '🎵', '🏃', '💊',
    '📚', '✈️', '🎁', '🐱', '🐶', '🌸',
    '☕', '🍺', '🎯', '💡', '🔧', '💼',
    '🏥', '🎓',
  ];

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -10), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10, end: 10), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10, end: -8), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8, end: 6), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 6, end: -4), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -4, end: 0), weight: 1),
    ]).animate(_shakeController);

    _saveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          // 动画完成后自动重置，避免下次进入时残留
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              _saveAnimController.reset();
            }
          });
        }
      });

    // 延迟设置默认分类
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initDefaultCategory();
    });
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _saveAnimController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _initDefaultCategory() {
    final asyncCategories = ref.read(
      _type == CategoryType.expense
          ? expenseCategoriesProvider
          : incomeCategoriesProvider,
    );
    asyncCategories.whenData((categories) {
      if (categories.isNotEmpty && _selectedCategory == null) {
        setState(() {
          _selectedCategory = categories.first;
        });
      }
    });
  }

  void _switchType(CategoryType newType) {
    if (_type == newType) return;
    HapticFeedback.lightImpact();
    setState(() {
      _type = newType;
      _selectedCategory = null;
    });
    // 设置新类型的默认分类
    final asyncCategories = ref.read(
      newType == CategoryType.expense
          ? expenseCategoriesProvider
          : incomeCategoriesProvider,
    );
    asyncCategories.whenData((categories) {
      if (categories.isNotEmpty) {
        setState(() {
          _selectedCategory = categories.first;
        });
      }
    });
  }

  void _onAmountChanged(String amountStr) {
    setState(() {
      _amountStr = amountStr;
    });
  }

  void _onQuickAmount(int amount) {
    HapticFeedback.lightImpact();
    _keyboardKey.currentState?.setAmount(amount.toString());
  }

  void _onCategorySelected(Category category) {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedCategory = category;
    });
  }

  Future<void> _saveTransaction() async {
    // 解析金额
    final amountFen = _keyboardKey.currentState?.currentAmountFen ?? 0;
    if (amountFen == 0) {
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入金额')),
      );
      return;
    }

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择分类')),
      );
      return;
    }

    HapticFeedback.mediumImpact();

    final transaction = Transaction(
      amount: amountFen,
      type: _type == CategoryType.expense
          ? TransactionType.expense
          : TransactionType.income,
      categoryId: _selectedCategory!.id!,
      note: _noteController.text.trim(),
      transactionDate: _selectedDate,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await ref.read(transactionsProvider.notifier).addTransaction(transaction);

    if (mounted) {
      _saveAnimController.forward();
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) {
        // 使用 GoRouter 的 pop 确保正确返回
        context.pop();
      }
    }
  }

  void _reset() {
    HapticFeedback.lightImpact();
    setState(() {
      _amountStr = '0';
      _noteController.clear();
      _selectedDate = DateTime.now();
    });
    _keyboardKey.currentState?.reset();
  }

  void _showEmojiPicker() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '选择表情',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _commonEmojis.map((emoji) => GestureDetector(
                onTap: () {
                  _noteController.text += emoji;
                  _noteController.selection = TextSelection.collapsed(
                    offset: _noteController.text.length,
                  );
                  Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncCategories = ref.watch(
      _type == CategoryType.expense
          ? expenseCategoriesProvider
          : incomeCategoriesProvider,
    );

    final isIncome = _type == CategoryType.income;

    return Scaffold(
      appBar: AppBar(
        title: const Text('记一笔'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        actions: [
          TextButton(
            onPressed: _reset,
            child: const Text('重置'),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // 收支切换栏
              _buildTypeSwitch(),

              // 金额显示区
              _buildAmountDisplay(),

              // 快捷金额按钮（用 AnimatedSize 平滑过渡，避免布局跳变）
              _buildQuickAmountsWrapper(),

              // 分类Grid
              Expanded(
                flex: 0,
                child: AsyncWidget<List<Category>>(
                  value: asyncCategories,
                  loading: const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, retry) => Center(
                    child: Text('加载分类失败: $e'),
                  ),
                  data: (categories) => CategoryGrid(
                    categories: categories,
                    selectedCategoryId: _selectedCategory?.id,
                    onCategorySelected: _onCategorySelected,
                    onManageCategories: () => context.go('/category'),
                  ),
                ),
              ),

              // 日期+备注行
              _buildNoteAndDateRow(),

              // 数字键盘（包含完成按钮）
              NumericKeyboard(
                key: _keyboardKey,
                onChanged: _onAmountChanged,
                isIncome: isIncome,
                onDone: _saveTransaction,
                onDateTap: () => _selectDate(context),
              ),
            ],
          ),

          // 保存成功动效
          _buildSaveOverlay(),
        ],
      ),
    );
  }

  /// 收支切换栏
  Widget _buildTypeSwitch() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _switchType(CategoryType.expense),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _type == CategoryType.expense
                      ? AppColors.expense
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  '支出',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _type == CategoryType.expense
                        ? Colors.white
                        : AppColors.textSecondary,
                    fontWeight: _type == CategoryType.expense
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _switchType(CategoryType.income),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _type == CategoryType.income
                      ? AppColors.income
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  '收入',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _type == CategoryType.income
                        ? Colors.white
                        : AppColors.textSecondary,
                    fontWeight: _type == CategoryType.income
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 金额显示区（含抖动动画）- 固定高度避免跳动
  Widget _buildAmountDisplay() {
    final isIncome = _type == CategoryType.income;
    final amountColor = isIncome ? AppColors.income : AppColors.expense;

    // 格式化金额显示
    String displayAmount = _amountStr;
    if (displayAmount == '0') {
      displayAmount = '0.00';
    } else if (!displayAmount.contains('.')) {
      displayAmount = '$displayAmount.00';
    } else {
      // 补齐小数位
      final parts = displayAmount.split('.');
      if (parts[1].length == 1) {
        displayAmount = '${parts[0]}.${parts[1]}0';
      }
    }

    final amountWidget = SizedBox(
      height: 80, // 增加高度确保数字完整显示
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '¥',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: amountColor,
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                displayAmount,
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: amountColor,
                  letterSpacing: -1,
                ),
                overflow: TextOverflow.visible,
              ),
            ),
          ],
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },
      child: amountWidget,
    );
  }

  /// 快捷金额按钮
  Widget _buildQuickAmounts() {
    final isIncome = _type == CategoryType.income;
    final accentColor = isIncome ? AppColors.income : AppColors.expense;
    final bgColor = isIncome ? AppColors.incomeLight : AppColors.expenseLight;

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: _quickAmounts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final amount = _quickAmounts[index];
          final isSelected = _amountStr == amount.toString();
          return GestureDetector(
            onTap: () => _onQuickAmount(amount),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected ? accentColor : AppColors.textHint,
                  width: 1,
                ),
                color: isSelected ? bgColor : Colors.transparent,
              ),
              alignment: Alignment.center,
              child: Text(
                '¥$amount',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? accentColor : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 快捷金额按钮包装器（固定高度 + 渐隐渐现，避免布局跳动）
  Widget _buildQuickAmountsWrapper() {
    return SizedBox(
      height: 44, // 固定高度：按钮高度(36) + 上下间距
      child: AnimatedOpacity(
        opacity: _amountStr == '0' ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: _amountStr == '0' ? _buildQuickAmounts() : const SizedBox(height: 36),
      ),
    );
  }

  /// 日期+备注行
  Widget _buildNoteAndDateRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          // 日期选择
          GestureDetector(
            onTap: () => _selectDate(context),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(_selectedDate),
                    style: const TextStyle(fontSize: 13),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 16),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // 备注输入
          Expanded(
            child: TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                hintText: '添加备注...',
                hintStyle: TextStyle(fontSize: 13),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                filled: true,
                fillColor: AppColors.background,
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13),
              maxLength: 50,
              buildCounter: (_, {required currentLength, required maxLength, required isFocused}) =>
                  null, // 隐藏字数统计
            ),
          ),
          // Emoji选择按钮
          IconButton(
            icon: const Icon(Icons.emoji_emotions_outlined, size: 20),
            onPressed: _showEmojiPicker,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            splashRadius: 18,
          ),
        ],
      ),
    );
  }

  /// 确认按钮
  Widget _buildConfirmButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: _saveTransaction,
          style: ElevatedButton.styleFrom(
            backgroundColor: _type == CategoryType.income
                ? AppColors.income
                : AppColors.expense,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            '确认记账',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  /// 保存成功动效覆盖层
  Widget _buildSaveOverlay() {
    return AnimatedBuilder(
      animation: _saveAnimController,
      builder: (context, child) {
        final value = _saveAnimController.value;
        // 动画未启动或已重置时隐藏
        if (value == 0) {
          return const SizedBox.shrink();
        }
        return IgnorePointer(
          child: Container(
            color: Colors.black.withValues(alpha: 0.3 * value),
            child: Center(
              child: Transform.scale(
                scale: value,
                child: const Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 80,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('zh', 'CN'),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return '今天';
    if (dateOnly == today.subtract(const Duration(days: 1))) return '昨天';

    return '${date.month}/${date.day}';
  }
}
