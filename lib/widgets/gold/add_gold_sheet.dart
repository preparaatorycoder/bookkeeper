import 'package:flutter/material.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/models/gold_asset.dart';

class AddGoldSheet extends StatefulWidget {
  final GoldAsset? asset;

  const AddGoldSheet({super.key, this.asset});

  @override
  State<AddGoldSheet> createState() => _AddGoldSheetState();
}

class _AddGoldSheetState extends State<AddGoldSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _noteCtrl;
  DateTime _buyDate = DateTime.now();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final a = widget.asset;
    _nameCtrl = TextEditingController(text: a?.name ?? '');
    _weightCtrl = TextEditingController(
      text: a != null ? (a.weight / 100).toString() : '',
    );
    _priceCtrl = TextEditingController(
      text: a != null ? (a.buyPrice / 100).toString() : '',
    );
    _noteCtrl = TextEditingController(text: a?.note ?? '');
    if (a != null) _buyDate = a.buyDate;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _weightCtrl.dispose();
    _priceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.asset != null;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    isEditing ? '编辑黄金资产' : '添加黄金资产',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: '名称',
                    hintText: '如：周大福金项链、工行如意金条',
                    prefixIcon: Icon(Icons.label_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入名称' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _weightCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: '克重 (g)',
                          hintText: '如 50',
                          prefixIcon: Icon(Icons.monitor_weight_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return '请输入克重';
                          final d = double.tryParse(v.trim());
                          if (d == null || d <= 0) return '请输入有效克重';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: '买入价 (元/克)',
                          hintText: '如 580',
                          prefixIcon: Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return '请输入买入价';
                          }
                          final d = double.tryParse(v.trim());
                          if (d == null || d <= 0) return '请输入有效价格';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _buyDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                      locale: const Locale('zh', 'CN'),
                    );
                    if (picked != null) {
                      setState(() => _buyDate = picked);
                    }
                  },
                  child: InputDecoration(
                    labelText: '购买日期',
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                    border: const OutlineInputBorder(),
                    hintText:
                        '${_buyDate.year}-${_buyDate.month.toString().padLeft(2, '0')}-${_buyDate.day.toString().padLeft(2, '0')}',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '备注（选填）',
                    prefixIcon: Icon(Icons.note_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      isEditing ? '保存修改' : '确认添加',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final asset = GoldAsset(
      name: _nameCtrl.text.trim(),
      weight: (double.parse(_weightCtrl.text.trim()) * 100).round(),
      buyPrice: (double.parse(_priceCtrl.text.trim()) * 100).round(),
      buyDate: _buyDate,
      note: _noteCtrl.text.trim(),
      createdAt: widget.asset?.createdAt ?? now,
      updatedAt: now,
    );

    if (widget.asset != null) {
      Navigator.of(context).pop(asset.copyWith(id: widget.asset!.id));
    } else {
      Navigator.of(context).pop(asset);
    }
  }
}
