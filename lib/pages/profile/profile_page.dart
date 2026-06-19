import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:bookkeeper/providers/settings_provider.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('分类管理'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/category'),
          ),
          ListTile(
            leading: const Icon(Icons.file_download_outlined),
            title: const Text('数据导出'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/export'),
          ),
          ListTile(
            leading: const Icon(Icons.file_upload_outlined),
            title: const Text('数据导入'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/import'),
          ),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('投资理财'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: 导航到投资模块
            },
          ),
          const Divider(),
          // 主题设置
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('主题模式'),
            trailing: Text(
              switch (themeMode) {
                ThemeMode.system => '跟随系统',
                ThemeMode.light => '浅色',
                ThemeMode.dark => '深色',
              },
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color,
                fontSize: 14,
              ),
            ),
            onTap: () => _showThemePicker(context, ref),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('运行日志'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/log'),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('关于'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: 关于页面
            },
          ),
        ],
      ),
    );
  }

  void _showThemePicker(BuildContext context, WidgetRef ref) {
    final currentMode = ref.read(themeModeProvider);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              const Text(
                '选择主题模式',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  Icons.brightness_auto,
                  color: currentMode == ThemeMode.system
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                title: const Text('跟随系统'),
                trailing: currentMode == ThemeMode.system
                    ? Icon(Icons.check,
                        color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.system);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.light_mode,
                  color: currentMode == ThemeMode.light
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                title: const Text('浅色'),
                trailing: currentMode == ThemeMode.light
                    ? Icon(Icons.check,
                        color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.dark_mode,
                  color: currentMode == ThemeMode.dark
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                title: const Text('深色'),
                trailing: currentMode == ThemeMode.dark
                    ? Icon(Icons.check,
                        color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}