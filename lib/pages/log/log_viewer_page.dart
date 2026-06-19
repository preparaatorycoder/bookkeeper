import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bookkeeper/core/utils/log_service.dart';

/// 日志级别过滤选项
enum _LogFilter { all, error, warning, info }

/// 每个级别对应的 (标记色, 正文色)
const Map<LogLevel, (Color, Color)> _kLevelColors = {
  LogLevel.info: (Color(0xFF9E9E9E), Color(0xFF424242)),
  LogLevel.warning: (Color(0xFFFF9800), Color(0xFFE65100)),
  LogLevel.error: (Color(0xFFE53935), Color(0xFFC62828)),
};

/// 运行日志查看 / 导出页面
class LogViewerPage extends StatefulWidget {
  const LogViewerPage({super.key});

  @override
  State<LogViewerPage> createState() => _LogViewerPageState();
}

class _LogViewerPageState extends State<LogViewerPage> {
  _LogFilter _filter = _LogFilter.all;

  /// 定时刷新，便于在页面打开期间看到新写入的日志
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  LogLevel? get _minLevel {
    switch (_filter) {
      case _LogFilter.all:
        return null;
      case _LogFilter.info:
        return LogLevel.info;
      case _LogFilter.warning:
        return LogLevel.warning;
      case _LogFilter.error:
        return LogLevel.error;
    }
  }

  List<Map<String, dynamic>> get _visibleLogs =>
      LogService.instance.getLogs(minLevel: _minLevel);

  Future<void> _onClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空日志'),
        content: const Text('确定要清空所有运行日志吗？此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await LogService.instance.clear();
    if (mounted) setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('日志已清空')),
      );
    }
  }

  Future<void> _onExport() async {
    final text = LogService.instance.exportAsText();
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已复制到剪贴板')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final logs = _visibleLogs;
    final total = LogService.instance.count;

    return Scaffold(
      appBar: AppBar(
        title: const Text('运行日志'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: '清空',
            onPressed: _onClear,
          ),
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: '导出',
            onPressed: _onExport,
          ),
        ],
      ),
      body: Column(
        children: [
          // 级别过滤
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<_LogFilter>(
              segments: const [
                ButtonSegment(value: _LogFilter.all, label: Text('全部')),
                ButtonSegment(value: _LogFilter.error, label: Text('错误')),
                ButtonSegment(value: _LogFilter.warning, label: Text('警告')),
                ButtonSegment(value: _LogFilter.info, label: Text('信息')),
              ],
              selected: {_filter},
              onSelectionChanged: (selection) {
                setState(() => _filter = selection.first);
              },
            ),
          ),
          const Divider(height: 1),
          // 日志列表
          Expanded(
            child: logs.isEmpty
                ? _buildEmpty(context)
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: logs.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 12, endIndent: 12),
                    itemBuilder: (context, index) =>
                        _LogTile(log: logs[index]),
                  ),
          ),
          const Divider(height: 1),
          // 底部计数
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.list_alt,
                    size: 16,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '共 $total 条日志'
                    '${_filter != _LogFilter.all ? '（当前过滤显示 ${logs.length} 条）' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: Theme.of(context)
                .textTheme
                .bodySmall
                ?.color
                ?.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            '暂无日志',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
          ),
        ],
      ),
    );
  }
}

/// 单条日志条目
class _LogTile extends StatelessWidget {
  const _LogTile({required this.log});

  final Map<String, dynamic> log;

  LogLevel get _level => LogLevel.values.firstWhere(
        (l) => l.name == log['level'],
        orElse: () => LogLevel.info,
      );

  DateTime get _timestamp => DateTime.parse(log['timestamp'] as String);

  @override
  Widget build(BuildContext context) {
    final level = _level;
    final colors = _kLevelColors[level]!;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 级别色条
          Container(
            width: 3,
            height: 44,
            margin: const EdgeInsets.only(top: 2, right: 10),
            decoration: BoxDecoration(
              color: colors.$1,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 第一行：时间 + 级别
                Row(
                  children: [
                    Text(
                      _formatTime(_timestamp),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                          ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: colors.$1
                            .withValues(alpha: isLight ? 0.12 : 0.25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        level.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: colors.$1,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // 消息正文
                SelectableText(
                  log['message'] as String? ?? '',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.$2,
                      ),
                ),
                // error 详情
                if ((log['errorDetail'] as String?)?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 2),
                  SelectableText(
                    'error: ${log['errorDetail']}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.$1,
                          fontFamily: 'monospace',
                        ),
                  ),
                ],
                // stacktrace
                if ((log['stackTrace'] as String?)?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 2),
                  SelectableText(
                    log['stackTrace'] as String,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          fontSize: 11,
                        ),
                    maxLines: 8,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    String three(int v) => v.toString().padLeft(3, '0');
    return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}.${three(dt.millisecond)}';
  }
}
