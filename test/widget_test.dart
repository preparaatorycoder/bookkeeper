// 基础 Widget 测试 — 验证应用可以正常启动
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bookkeeper/main.dart';

void main() {
  testWidgets('App launches and shows main title', (WidgetTester tester) async {
    // 构建应用
    await tester.pumpWidget(const ProviderScope(child: BookkeeperApp()));
    // 等待异步初始化完成
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 验证应用标题存在
    expect(find.text('极速记账'), findsOneWidget);
  });
}
