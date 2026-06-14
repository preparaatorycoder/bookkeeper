import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:bookkeeper/pages/home/home_page.dart';
import 'package:bookkeeper/pages/record/record_page.dart';
import 'package:bookkeeper/pages/statistics/statistics_page.dart';
import 'package:bookkeeper/pages/profile/profile_page.dart';

/// 全局路由Key
final rootNavigatorKey = GlobalKey<NavigatorState>();
final shellNavigatorKey = GlobalKey<NavigatorState>();

/// GoRouter配置
final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  routes: [
    // 底部导航的Shell路由（保持底部栏不变）
    ShellRoute(
      navigatorKey: shellNavigatorKey,
      builder: (context, state, child) => MainScaffold(child: child),
      routes: [
        GoRoute(
          path: '/',
          name: 'home',
          pageBuilder: (context, state) => CustomTransitionPage(
            key: state.pageKey,
            child: const HomePage(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 200),
          ),
        ),
        GoRoute(
          path: '/statistics',
          name: 'statistics',
          pageBuilder: (context, state) => CustomTransitionPage(
            key: state.pageKey,
            child: const StatisticsPage(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 200),
          ),
        ),
        GoRoute(
          path: '/profile',
          name: 'profile',
          pageBuilder: (context, state) => CustomTransitionPage(
            key: state.pageKey,
            child: const ProfilePage(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 200),
          ),
        ),
      ],
    ),
    // 记账页面（全屏，从底部滑入，不在Shell中）
    GoRoute(
      path: '/record',
      name: 'record',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const RecordPage(),
        transitionsBuilder:
            (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutBack,
              ),
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    ),
  ],
);

/// 底部Tab索引
enum BottomTab { home, record, statistics, profile }

/// 当前底部Tab Provider
final currentTabProvider = StateProvider<BottomTab>((ref) => BottomTab.home);

/// 主框架页面（包含底部导航）
class MainScaffold extends ConsumerStatefulWidget {
  final Widget child;

  const MainScaffold({super.key, required this.child});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fabController;
  late final Animation<double> _fabRotation;
  late final Animation<double> _button1Animation;
  late final Animation<double> _button2Animation;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _fabRotation = Tween<double>(begin: 0, end: math.pi / 4).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.easeOutBack),
    );

    // 按钮1（"记一笔"），靠近FAB，先出现，间隔 0.0~0.6
    _button1Animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fabController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    // 按钮2（"快速记账"），远离FAB，延迟出现，间隔 0.15~0.75
    _button2Animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fabController,
        curve: const Interval(0.15, 0.75, curve: Curves.easeOutBack),
      ),
    );
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  void _toggleFab() {
    if (_fabController.status == AnimationStatus.dismissed) {
      _fabController.forward();
    } else {
      _fabController.reverse();
    }
  }

  void _closeFab() {
    if (_fabController.status != AnimationStatus.dismissed) {
      _fabController.reverse();
    }
  }

  void _onQuickRecord() {
    _closeFab();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('快速记账功能')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = ref.watch(currentTabProvider);
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: Stack(
        children: [
          // 页面内容
          widget.child,

          // 全屏遮罩层（FAB展开时显示）
          AnimatedBuilder(
            animation: _fabController,
            builder: (context, _) {
              return Opacity(
                opacity: _fabController.value * 0.3,
                child: IgnorePointer(
                  ignoring: _fabController.value < 0.01,
                  child: GestureDetector(
                    onTap: _closeFab,
                    child: const ColoredBox(color: Colors.black),
                  ),
                ),
              );
            },
          ),

          // 展开的操作按钮（位于FAB上方）
          Positioned(
            bottom: 80 + bottomPadding,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _fabController,
              builder: (context, _) {
                return Opacity(
                  opacity: (_fabController.value * 1.5).clamp(0.0, 1.0),
                  child: IgnorePointer(
                    ignoring: _fabController.value < 0.01,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // 快速记账（延迟出现，位于上方，远离FAB）
                        _ActionButton(
                          animation: _button2Animation,
                          label: '快速记账',
                          icon: Icons.flash_on,
                          onTap: _onQuickRecord,
                        ),
                        const SizedBox(height: 16),
                        // 记一笔（先出现，位于下方，更靠近FAB）
                        _ActionButton(
                          animation: _button1Animation,
                          label: '记一笔',
                          icon: Icons.edit_note,
                          onTap: () {
                            _closeFab();
                            context.go('/record');
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: SizedBox(
        width: 56,
        height: 56,
        child: FloatingActionButton(
          onPressed: _toggleFab,
          elevation: 4,
          shape: const CircleBorder(),
          child: AnimatedBuilder(
            animation: _fabController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _fabRotation.value,
                child: child,
              );
            },
            child: const Icon(Icons.add, size: 32),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        height: 64,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _NavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: '首页',
              isActive: currentTab == BottomTab.home,
              onTap: () {
                _closeFab();
                ref.read(currentTabProvider.notifier).state = BottomTab.home;
                context.go('/');
              },
            ),
            const SizedBox(width: 48), // 中间留给FAB
            _NavItem(
              icon: Icons.bar_chart_outlined,
              activeIcon: Icons.bar_chart,
              label: '统计',
              isActive: currentTab == BottomTab.statistics,
              onTap: () {
                _closeFab();
                ref.read(currentTabProvider.notifier).state =
                    BottomTab.statistics;
                context.go('/statistics');
              },
            ),
            _NavItem(
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              label: '我的',
              isActive: currentTab == BottomTab.profile,
              onTap: () {
                _closeFab();
                ref.read(currentTabProvider.notifier).state =
                    BottomTab.profile;
                context.go('/profile');
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// 底部导航项
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color activeColor = colors.primary;
    final Color inactiveColor = colors.onSurfaceVariant.withValues(alpha: 0.6);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: isActive ? 1.15 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        child: SizedBox(
          width: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 图标（带切换动画：轮廓 ↔ 实心）
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: Icon(
                  isActive ? activeIcon : icon,
                  key: ValueKey<String>('${isActive}_$label'),
                  size: 24,
                  color: isActive ? activeColor : inactiveColor,
                ),
              ),
              const SizedBox(height: 2),
              // 标签文字（带颜色过渡动画）
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  color: isActive ? activeColor : inactiveColor,
                ),
                child: Text(label),
              ),
              // 选中指示器小圆点
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isActive ? 4 : 0,
                height: isActive ? 4 : 0,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: isActive ? activeColor : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// FAB展开后的操作按钮
class _ActionButton extends StatelessWidget {
  final Animation<double> animation;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.animation,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - animation.value)),
            child: child,
          ),
        );
      },
      child: Material(
        color: colors.primary,
        borderRadius: BorderRadius.circular(28),
        elevation: 4,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
