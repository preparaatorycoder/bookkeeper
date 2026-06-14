import 'package:flutter/material.dart';

import 'fade_in.dart';
import 'slide_in.dart';

/// 列表交错动画组件，对 children 列表中的每个子项按 index 延迟依次出现
class StaggeredListAnimation extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDuration; // 每项动画时长
  final int baseDelay; // 基础延迟，毫秒
  final int staggerDelay; // 每项递增延迟，毫秒

  const StaggeredListAnimation({
    super.key,
    required this.children,
    this.itemDuration = const Duration(milliseconds: 300),
    this.baseDelay = 0,
    this.staggerDelay = 50,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(children.length, (index) {
        return SlideIn(
          duration: itemDuration,
          delay: baseDelay + index * staggerDelay,
          offset: const Offset(0, 0.15),
          child: FadeIn(
            duration: itemDuration,
            delay: baseDelay + index * staggerDelay,
            child: children[index],
          ),
        );
      }),
    );
  }
}
