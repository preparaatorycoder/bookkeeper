# 极速记账 UI 精修与交互优化 - 设计文档

## 概述

对极速记账 Flutter 应用进行全面的 UI 精修和交互优化，涵盖暗黑模式、动画系统、公共组件增强、页面重构、导航美化及视觉统一。

## 执行策略：三层递进

```
Layer 1: 基础层 ── 暗黑模式 + 动画系统 + 公共组件
Layer 2: 页面层 ── 首页改版 + 记账页UX + 导航美化
Layer 3: 精修层 ── 动效联动 + 状态统一 + 视觉统一
```

每层独立可交付，后一层建立在前一层基础设施之上，无返工。

---

## Layer 1：基础层

### 1.1 暗黑模式

**文件：** `lib/core/theme/app_colors.dart`

新增暗色变量命名空间：

```dart
class DarkColors {
  static const Color surface = Color(0xFF1A1A2E);
  static const Color background = Color(0xFF121212);
  static const Color card = Color(0xFF1E1E32);
  static const Color textPrimary = Color(0xFFE0E0E0);
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color textHint = Color(0xFF616161);
  static const Color divider = Color(0xFF2C2C3E);
  static const Color keyboardBg = Color(0xFF1E1E2E);
  static const Color keyboardKeyBg = Color(0xFF2A2A3E);
  // 主色保持原样，仅加深背景
}
```

**文件：** `lib/core/theme/app_theme.dart`

新增 `AppTheme.dark` 静态 getter，基于 `ColorScheme.dark` 构建。主色不变，背景/卡片/文字色使用暗色变量。

**文件：** `lib/main.dart`

```dart
MaterialApp(
  themeMode: ref.watch(themeModeProvider), // light / dark / system
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
)
```

**文件：** `lib/providers/settings_provider.dart`（新建）

```dart
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
```

Profile 页新增主题切换入口（跟随系统 / 浅色 / 深色），通过 `shared_preferences` 持久化。

### 1.2 动画系统抽象

**目录：** `lib/widgets/animation/`

| 文件 | 组件 | 行为 |
|------|------|------|
| `fade_in.dart` | `FadeIn` | 透明度 0→1，支持 `duration`、`delay` |
| `scale_in.dart` | `ScaleIn` | 缩放 0.8→1.0 + 透明度，用于按钮反馈 |
| `slide_in.dart` | `SlideIn` | 从指定方向滑入，用于页面元素入场 |
| `staggered_list.dart` | `StaggeredListAnimation` | 子项按 index 延迟交错出现 |
| `shimmer.dart` | `Shimmer` | 骨架屏闪烁效果，用于加载占位 |

所有组件基于 `AnimatedWidget` / `AnimationController`，而非第三方库。

### 1.3 公共组件增强

**文件：** `lib/widgets/common/common_widgets.dart`

| 组件 | 改动 |
|------|------|
| `LoadingWidget` | 新增可选模式：`circular`（默认）、`skeleton`（骨架屏）。Skeleton 模式渲染灰色占位条。 |
| `EmptyState` | icon 可选 `ImageProvider`（插画图）+ `action` 按钮样式增强。 |
| `ErrorWidget`（新增） | 错误图标 + 消息 + 重试按钮。遵循设计规范配色。 |
| `AsyncWidget`（新增） | 统一的数据加载模板：`AsyncValue<T>` → 自动分配 loading/empty/error/data 分支。 |

```dart
class AsyncWidget<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget? loading;
  final Widget? empty; // 通过 data 返回 null 时触发
  final Widget Function(Object e, VoidCallback retry)? error;
}
```

---

## Layer 2：页面层

### 2.1 首页改版

**文件：** `lib/pages/home/home_page.dart`

**布局结构（从上到下）：**

1. **月份切换器** — 左侧年份，中间月份，右侧箭头（样式微调）
2. **今日摘要行** — `今日支出 ¥XXX / 今日收入 ¥XXX`（新增，取当天交易）
3. **月度汇总卡片** — 支出 / 收入 / 结余。改为横向滑动 `PageView`，最多 3 页：月度汇总 → 分类对比 → 预算进度
4. **快捷操作行** — 3 个按钮：「记一笔」「统计」「预算」水平排列
5. **分类占比饼图** — 环图保留，点击饼图穿透到统计页
6. **交易记录** — **按日期分组**（今天 / 昨天 / 月/日）+ 交错入场动画

**交易列表交互：**
- 左右滑动删除（`Dismissible`），替代原来长按弹窗
- 点击进入编辑（待未来实现）
- 空状态增强：无记录时显示更友好的提示

**DAO 调整：** `transaction_dao.dart` 中 `getByMonth` 保持原样，新增 `getTodaySummary()` 方法。

### 2.2 记账页 UX 优化

**文件：** `lib/pages/record/record_page.dart`

| 改进 | 实现 |
|------|------|
| 震动反馈 | 数字键按下调 `HapticFeedback.lightImpact()` |
| 快捷金额 | 金额显示下方增加一排预设金额 Chip：`[上次金额] [¥10] [¥20] [¥50] [¥100]`，从 Provider 读取上次金额 |
| 分类网格 | 4 列 → 5 列，高度自适应（根据分类数量决定行数） |
| 保存动效 | 确认按钮 → `CircularProgressIndicator` → `Icon(Icons.check)` → 自动 pop |
| 空金额抖动 | 点击确认时金额为 0 → 金额文本抖动动画 + 红色提示 |
| 备注增强 | 支持快捷 Emoji 选择（在备注栏右侧加 😊 按钮弹出面板） |

### 2.3 导航美化

**文件：** `lib/routes/app_router.dart`（`MainScaffold`）

| 改进 | 实现 |
|------|------|
| FAB 点击动画 | `AnimatedRotation`：`0 → 0.25`（45° 旋转）。旋转后弹出子菜单项（记账 / 转账 / 批量）。菜单使用 `OverlayEntry` 或 `showMenu` |
| 底部导航 | 底部图标选中态使用 `AnimatedSwitcher` 切换填充/描边。新增底部细指示条（选中 tab 下 4px 蓝色圆角条） |
| 页面过渡 | 记账页返回时添加缩小 + 透明度动画。首页/统计/个人页面切换使用淡入淡出 |

---

## Layer 3：精修层

### 3.1 页面动效

| 动效 | 实现 |
|------|------|
| 列表交错动画 | `StaggeredListAnimation(index: i, child: item)` - 延迟按 index × 50ms |
| 数字滚动动画 | `TweenAnimationBuilder<int>(tween: IntTween(begin: old, end: new), duration: 600ms)` |
| 饼图入场 | `fl_chart` 原生支持：设置 `PieChartData(sections: ..., sectionsSpace: 2)` + 动画驱动 |
| 月份切换过渡 | `AnimatedSwitcher` + `FadeTransition` + `SlideTransition` |

### 3.2 状态联动统一

所有 Provider 加载场景统一遵循：

```
AsyncValue → loading → Shimmer/Skeleton
           → error  → ErrorWidget + 重试按钮
           → data   → data.isEmpty ? EmptyState : ContentWidget
```

- **首页**：交易列表、分类统计
- **统计页**：图表数据（P2）
- **记账页**：分类加载
- **个人页**：预算数据、投资数据（P2）

### 3.3 视觉统一

| 维度 | 标准 |
|------|------|
| 间距 | 4-8-12-16-20-24-32，全局遵守 |
| 卡片圆角 | 所有卡片 `borderRadius: 16` |
| 卡片阴影 | 常规卡片 `elevation: 2`，列表/表格 `elevation: 0`，使用 `boxShadow` 自定义 |
| 图标风格 | 导航栏使用 `_outlined` 版描边图标，选中态用填充版 |
| 字体 | `PingFangSC` 全局生效，确认所有 `TextStyle` 继承 fontFamily |
| 颜色引用 | 所有颜色通过 `Theme.of(context).colorScheme` 或 `AppColors` 引用，无硬编码 |

---

## 文件变更总表

| 文件 | 操作 | 所属层 |
|------|------|--------|
| `lib/core/theme/app_colors.dart` | 修改 | L1 |
| `lib/core/theme/app_theme.dart` | 修改 | L1 |
| `lib/main.dart` | 修改 | L1 |
| `lib/providers/settings_provider.dart` | 新建 | L1 |
| `lib/widgets/animation/fade_in.dart` | 新建 | L1 |
| `lib/widgets/animation/scale_in.dart` | 新建 | L1 |
| `lib/widgets/animation/slide_in.dart` | 新建 | L1 |
| `lib/widgets/animation/staggered_list.dart` | 新建 | L1 |
| `lib/widgets/animation/shimmer.dart` | 新建 | L1 |
| `lib/widgets/common/common_widgets.dart` | 修改 | L1+L3 |
| `lib/core/database/dao/transaction_dao.dart` | 修改 | L2 |
| `lib/pages/home/home_page.dart` | 修改 | L2+L3 |
| `lib/pages/record/record_page.dart` | 修改 | L2 |
| `lib/routes/app_router.dart` | 修改 | L2 |
| `lib/pages/profile/profile_page.dart` | 修改 | L2 |
| test 文件按需更新 | 修改 | - |
