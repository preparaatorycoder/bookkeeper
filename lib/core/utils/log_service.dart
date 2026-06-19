/// 全局日志服务
library;

import 'dart:async';

/// 日志级别
enum LogLevel {
  /// 普通信息
  info,

  /// 警告
  warning,

  /// 错误
  error,
}

/// 单条日志记录（内部使用）
class _LogEntry {
  _LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
    this.errorDetail,
    this.stackTrace,
  });

  final DateTime timestamp;
  final LogLevel level;
  final String message;
  final String? errorDetail;
  final String? stackTrace;
}

/// 全局单例日志服务
///
/// 线程安全说明：
/// Dart 在单 Isolate 中执行事件循环，同步代码不会被中断，
/// 因此对 [_logs] 的同步读写操作天然是原子的。
///
/// 为应对未来可能引入的异步操作（如持久化到磁盘），
/// 这里额外实现了一个基于 [Completer] 链的简单互斥锁，
/// 通过 [_withLock] 串行化所有访问，避免异步任务交叉执行导致的状态错乱。
class LogService {
  LogService._();

  /// 全局单例
  static final LogService instance = LogService._();

  /// 日志存储
  final List<_LogEntry> _logs = [];

  /// 最大保留条数（FIFO，超出后丢弃最旧的）
  static const int _maxLogs = 500;

  // ---------------- 简单的异步互斥锁 ----------------
  Future<void> _lockChain = Future<void>.value();

  /// 串行化执行一个异步操作，保证同一时刻只有一个任务在访问 [_logs]。
  Future<T> _withLock<T>(Future<T> Function() action) async {
    final previous = _lockChain;
    final completer = Completer<void>();
    _lockChain = completer.future;
    try {
      await previous;
      return await action();
    } finally {
      completer.complete();
    }
  }

  // ---------------- 公开 API ----------------

  /// 记录普通日志
  void info(String message) => _record(LogLevel.info, message);

  /// 记录警告
  void warning(String message) => _record(LogLevel.warning, message);

  /// 记录错误（自动附带堆栈信息）
  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _record(
      LogLevel.error,
      message,
      errorDetail: error?.toString(),
      stackTrace: stackTrace?.toString(),
    );
  }

  /// 获取所有日志（最新在前）。
  ///
  /// 可通过 [minLevel] 过滤最低级别。
  List<Map<String, dynamic>> getLogs({LogLevel? minLevel}) {
    // 同步读取：单 Isolate 下原子，无需加锁
    final result = <Map<String, dynamic>>[];
    for (var i = _logs.length - 1; i >= 0; i--) {
      final entry = _logs[i];
      if (minLevel != null && entry.level.index < minLevel.index) {
        continue;
      }
      result.add(_entryToMap(entry));
    }
    return result;
  }

  /// 清空所有日志（异步加锁，便于将来与持久化联动）
  Future<void> clear() => _withLock(() async {
        _logs.clear();
      });

  /// 导出为纯文本字符串（用于复制/分享）。
  ///
  /// 格式：`[HH:mm:ss.mmm] [LEVEL] message\n  error: ...\n  stacktrace: ...`
  String exportAsText() {
    final buffer = StringBuffer();
    buffer.writeln('=== 运行日志（导出于 ${_formatDateTime(DateTime.now())}）===');
    buffer.writeln('共 ${_logs.length} 条');
    buffer.writeln();

    // 最旧在前，便于阅读时间线
    for (final entry in _logs) {
      buffer.writeln(_formatEntry(entry));
    }
    return buffer.toString();
  }

  /// 当前日志总条数
  int get count => _logs.length;

  // ---------------- 内部方法 ----------------

  void _record(
    LogLevel level,
    String message, {
    String? errorDetail,
    String? stackTrace,
  }) {
    // 同步写入：单 Isolate 下原子，无需加锁
    _logs.add(
      _LogEntry(
        timestamp: DateTime.now(),
        level: level,
        message: message,
        errorDetail: errorDetail,
        stackTrace: stackTrace,
      ),
    );
    // 超出上限则丢弃最旧条目
    if (_logs.length > _maxLogs) {
      _logs.removeRange(0, _logs.length - _maxLogs);
    }
  }

  Map<String, dynamic> _entryToMap(_LogEntry entry) {
    return {
      'timestamp': entry.timestamp.toIso8601String(),
      'level': entry.level.name,
      'message': entry.message,
      'errorDetail': entry.errorDetail,
      'stackTrace': entry.stackTrace,
    };
  }

  String _formatEntry(_LogEntry entry) {
    final time = _formatTime(entry.timestamp);
    final level = entry.level.name.toUpperCase();
    final buffer = StringBuffer('[$time] [$level] ${entry.message}');
    if (entry.errorDetail != null && entry.errorDetail!.isNotEmpty) {
      buffer.writeln();
      buffer.write('  error: ${entry.errorDetail}');
    }
    if (entry.stackTrace != null && entry.stackTrace!.isNotEmpty) {
      buffer.writeln();
      buffer.write('  stacktrace:\n${_indent(entry.stackTrace!)}');
    }
    return buffer.toString();
  }

  String _formatTime(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    String three(int v) => v.toString().padLeft(3, '0');
    return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}.${three(dt.millisecond)}';
  }

  String _formatDateTime(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  String _indent(String text) {
    return text.split('\n').map((line) => '    $line').join('\n');
  }
}
