//
//  n_traceless_load_mixin.dart
//  flutter_templet_project
//
//  Created by shang on 2026/5/14 10:30.
//  Copyright © 2026/5/14 shang. All rights reserved.
//

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_templet_project/basicWidget/refresh/n_easy_refresh_mixin.dart';

/// 无痕加载更多（接近底部触发，无 footer）
///
/// [scrollController] 必须由外部通过 setter 注入，dispose 由外部负责；
/// 本 mixin 只在 [dispose] 时移除监听，不释放 controller。
mixin NTracelessLoadMixin<W extends StatefulWidget> on State<W> {
  bool _isLoading = false;

  late final _loader = _ScrollLoadTrigger(
    canLoad: () => !_isLoading && hasNextPage,
    triggerDistance: () => triggerDistance,
    onLoad: () async {
      _isLoading = true;
      try {
        await onLoad();
      } finally {
        _isLoading = false;
      }
    },
  );

  /// 是否正在加载更多
  bool get isLoading => _isLoading;

  /// ScrollController 绑定到滚动视图
  ScrollController get scrollController {
    final controller = _loader.controller;
    assert(controller != null, 'scrollController 尚未初始化，请在 initState 之后使用');
    return controller!;
  }

  /// 注入 ScrollController（外部持有并负责 dispose）
  set scrollController(ScrollController value) => _loader.controller = value;

  /// 触发加载更多时距滚动视图底部的距离（逻辑像素）
  double get triggerDistance => 200;

  /// 是否有下一页
  bool get hasNextPage => throw UnimplementedError("hasNextPage");

  /// 加载更多实现
  Future<void> onLoad() async => throw UnimplementedError("onLoad");

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }
}

/// 无痕加载更多（复用父类 [NListRefreshMixin] 的分页 [onLoad]，不覆盖分页实现）
///
/// [scrollController] 必须由外部通过 setter 注入，dispose 由外部负责；
/// 本 mixin 只在 [dispose] 时移除监听，不释放 controller。
mixin NTracelessEasyRefreshLoadMixin<W extends StatefulWidget, T> on NListRefreshStateMixin<W, T> {
  late final _loader = _ScrollLoadTrigger(
    // 使用父类 isLoading，避免双标志不同步
    canLoad: () => !isLoading && hasNextPage,
    triggerDistance: () => triggerDistance,
    // 走父类分页 onLoad（内部自带 try/catch/finally 与 finishLoad），不在此覆盖
    onLoad: onLoad,
  );

  /// ScrollController 绑定到滚动视图
  ScrollController get scrollController {
    final controller = _loader.controller;
    assert(controller != null, 'scrollController 尚未初始化，请在 initState 之后使用');
    return controller!;
  }

  /// 注入 ScrollController（外部持有并负责 dispose）
  set scrollController(ScrollController value) => _loader.controller = value;

  /// 触发加载请求距离（逻辑像素）
  double get triggerDistance => 200;

  /// 是否有下一页（复用父类 hasMore）
  bool get hasNextPage => indicator != IndicatorResult.noMore;

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }
}

/// 滚动监听加载触发器：统一处理 ScrollController 绑定、近底判断与异常上报
class _ScrollLoadTrigger {
  _ScrollLoadTrigger({
    required this.canLoad,
    required this.triggerDistance,
    required this.onLoad,
  });

  /// 是否可以触发加载（由宿主 mixin 提供加载中/是否有下一页的判断）
  final bool Function() canLoad;

  /// 距底部触发距离（逻辑像素）
  final double Function() triggerDistance;

  /// 加载回调
  final Future<void> Function() onLoad;

  ScrollController? _controller;

  ScrollController? get controller => _controller;

  set controller(ScrollController? value) {
    if (identical(_controller, value)) {
      return;
    }
    _controller?.removeListener(_onScroll);
    _controller = value;
    _controller?.addListener(_onScroll);
  }

  void dispose() {
    controller = null;
  }

  void _onScroll() {
    _tryLoadMore();
  }

  Future<void> _tryLoadMore() async {
    final controller = _controller;
    if (controller == null || !canLoad()) {
      return;
    }
    // 用 positions 兜底：多列表共享/未挂载时避免 position 断言异常
    final position = controller.positions.firstOrNull;
    if (position == null) {
      return;
    }
    if (position.pixels < position.maxScrollExtent - triggerDistance()) {
      return;
    }
    try {
      await onLoad();
    } catch (e, s) {
      // 加载失败不阻断滚动，上报错误；避免 unhandled exception 与加载中状态卡死
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: s,
          library: 'n_traceless_load_mixin',
          context: ErrorDescription('无痕加载更多失败'),
        ),
      );
    }
  }
}
