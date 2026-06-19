import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bookkeeper/core/database/database_helper.dart';
import 'package:bookkeeper/core/theme/app_theme.dart';
import 'package:bookkeeper/core/utils/log_service.dart';
import 'package:bookkeeper/providers/settings_provider.dart';
import 'package:bookkeeper/routes/app_router.dart';

// Web 平台专用导入，避免在 Android/iOS 编译时报错
import 'web_init_stub.dart' if (dart.library.html) 'web_init.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 注册全局错误捕获：Flutter 框架抛出的错误
  FlutterError.onError = (FlutterErrorDetails details) {
    LogService.instance.error(
      'FlutterError: ${details.exceptionAsString()}',
      error: details.exception,
      stackTrace: details.stack,
    );
    // 同时交给默认处理（控制台打印），便于开发调试
    FlutterError.presentError(details);
  };

  // 注册全局错误捕获：未被 try/catch 包裹的异步错误
  PlatformDispatcher.instance.onError = (error, stack) {
    LogService.instance.error(
      'Unhandled async error: $error',
      error: error,
      stackTrace: stack,
    );
    return true; // 表示已处理，避免 app 退出
  };

  // 全屏沉浸式模式（延伸到状态栏区域）
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
  );
  // 设置状态栏图标为深色（适配浅色背景）
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  // Web 平台使用 WASM SQLite 后端
  if (kIsWeb) {
    initWebDatabase();
  }

  // 初始化数据库（前后各记一条日志，便于追踪启动流程）
  LogService.instance.info('App 启动中，开始初始化数据库');
  await DatabaseHelper.instance.database;
  LogService.instance.info('数据库初始化完成，App 准备就绪');

  runApp(const ProviderScope(child: BookkeeperApp()));
}

class BookkeeperApp extends ConsumerWidget {
  const BookkeeperApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: '极速记账',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        // 全局确保安全区域内边距正确处理
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: MediaQuery.of(context).padding,
          ),
          child: child!,
        );
      },
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      locale: const Locale('zh', 'CN'),
    );
  }
}