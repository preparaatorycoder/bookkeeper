# 极速记账 UI 精修 - 实现计划

## 执行策略
分层递进，每层独立可交付。使用 subagent 并行执行。

## Layer 1：基础层（3 个子任务，可并行）

### 1.1 暗黑模式主题系统
**文件：**
- `lib/core/theme/app_colors.dart` — 新增 DarkColors 命名空间
- `lib/core/theme/app_theme.dart` — 新增 AppTheme.dark
- `lib/main.dart` — 添加 themeMode / darkTheme
- `lib/providers/settings_provider.dart` — 新建，themeMode Provider
- `lib/pages/profile/profile_page.dart` — 新增主题切换入口
- `pubspec.yaml` — 添加 shared_preferences 依赖

### 1.2 动画系统
**新建文件（5个）：**
- `lib/widgets/animation/fade_in.dart`
- `lib/widgets/animation/scale_in.dart`
- `lib/widgets/animation/slide_in.dart`
- `lib/widgets/animation/staggered_list.dart`
- `lib/widgets/animation/shimmer.dart`

### 1.3 公共组件增强
**文件：** `lib/widgets/common/common_widgets.dart`
- LoadingWidget 增加 skeleton 模式
- EmptyState 增强
- 新增 ErrorWidget
- 新增 AsyncWidget<T>

---

## Layer 2：页面层（3 个子任务，可部分并行）

### 2.1 首页改版
**文件：** `lib/pages/home/home_page.dart`
- 今日摘要行
- 快捷操作按钮行
- 按日期分组交易列表
- 横向滑动汇总卡片（PageView）
- Dismissible 滑动删除

**文件：** `lib/core/database/dao/transaction_dao.dart`
- 新增 getTodaySummary()

### 2.2 记账页 UX 优化
**文件：** `lib/pages/record/record_page.dart`
- 震动反馈
- 快捷金额按钮
- 分类网格 4→5列
- 保存动效
- 空金额抖动
- Emoji 选择器

### 2.3 导航美化
**文件：** `lib/routes/app_router.dart`（MainScaffold）
- FAB 旋转展开动画
- 底部导航选中态增强
- 页面过渡曲线调整

---

## Layer 3：精修层（可并行）

### 3.1 动效集成
**文件：**
- `lib/pages/home/home_page.dart` — 数字滚动、列表交错、饼图动画、月份切换过渡
- `lib/pages/record/record_page.dart` — 保存成功动画

### 3.2 状态统一
**文件：**
- `lib/widgets/common/common_widgets.dart` — AsyncWidget（L1 已建）
- 各页面改用 AsyncWidget

### 3.3 视觉统一
**文件：**
- 各页面（间距、圆角、阴影、图标风格审查）
