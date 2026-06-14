import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bookkeeper/widgets/animation/shimmer.dart';

/// 加载模式
enum LoadingMode { circular, skeleton }

/// 空状态提示Widget
class EmptyState extends StatelessWidget {
  /// 可选图片，放在 icon 上方
  final Widget? image;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    this.image,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (image != null) ...[
              image!,
              const SizedBox(height: 16),
            ],
            Icon(icon, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 加载中Widget
///
/// 支持 circular（默认转圈）和 skeleton（骨架屏）两种模式。
/// skeleton 模式渲染占位布局，借助 [Shimmer] 实现闪烁效果。
class LoadingWidget extends StatelessWidget {
  final String? message;
  final LoadingMode mode;

  const LoadingWidget({
    super.key,
    this.message,
    this.mode = LoadingMode.circular,
  });

  @override
  Widget build(BuildContext context) {
    if (mode == LoadingMode.skeleton) {
      return _buildSkeleton();
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 模拟标题行
            shimmerBox(height: 20, width: 240),
            const SizedBox(height: 16),
            // 3 行灰色圆角矩形条，交替宽度（模拟多行文本）
            shimmerBox(height: 14, width: double.infinity),
            const SizedBox(height: 8),
            shimmerBox(height: 14, width: 280),
            const SizedBox(height: 8),
            shimmerBox(height: 14, width: 200),
            const SizedBox(height: 24),
            // 模拟卡片区域
            shimmerBox(height: 100, width: double.infinity, radius: 12),
            const SizedBox(height: 16),
            shimmerBox(height: 14, width: double.infinity),
            const SizedBox(height: 8),
            shimmerBox(height: 14, width: 260),
          ],
        ),
      ),
    );
  }
}

/// 错误显示Widget
class ErrorDisplay extends StatelessWidget {
  final String message;
  final IconData icon;
  final VoidCallback? onRetry;
  final String? retryText;

  const ErrorDisplay({
    super.key,
    this.message = '加载失败',
    this.icon = Icons.cloud_off_outlined,
    this.onRetry,
    this.retryText = '重试',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(color: Colors.grey, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(retryText ?? '重试'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 统一处理 [AsyncValue] 的三种状态
///
/// 通常配合 Riverpod 的 [Consumer] 使用：
/// ```dart
/// Consumer(builder: (context, ref, _) {
///   final value = ref.watch(someProvider);
///   return AsyncWidget(
///     value: value,
///     data: (data) => MyContent(data: data),
///     error: (error, retry) => ErrorDisplay(
///       message: error.toString(),
///       onRetry: () => ref.invalidate(someProvider),
///     ),
///   );
/// });
/// ```
///
/// [error] 回调的 `retry` 参数默认为空操作，建议外部通过 `ref.invalidate` 实现重试。
class AsyncWidget<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget? loading;
  final Widget Function()? empty;
  final Widget Function(Object error, VoidCallback retry)? error;
  final bool Function(T data)? isEmptyOverride;

  const AsyncWidget({
    super.key,
    required this.value,
    required this.data,
    this.loading,
    this.empty,
    this.error,
    this.isEmptyOverride,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => loading ?? const LoadingWidget(mode: LoadingMode.skeleton),
      error: (e, stack) {
        if (error != null) {
          // retry 默认为空操作，外部可自行提供 retry 回调
          return error!(e, () {});
        }
        return ErrorDisplay(
          message: e.toString(),
          onRetry: null,
        );
      },
      data: (T d) {
        if (isEmptyOverride != null && isEmptyOverride!(d)) {
          return empty?.call() ?? data(d);
        }
        return data(d);
      },
    );
  }
}
