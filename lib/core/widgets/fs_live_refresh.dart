import 'dart:async';

import 'package:flutter/material.dart';

/// Reads what [child] shows again once a minute, and at once when the person comes back to the
/// app or browser tab, so work done by other people appears without a manual refresh.
class FsLiveRefresh extends StatefulWidget {
  static const every = Duration(minutes: 1);

  final VoidCallback onRefresh;
  final Widget child;

  const FsLiveRefresh({super.key, required this.onRefresh, required this.child});

  @override
  State<FsLiveRefresh> createState() => _FsLiveRefreshState();
}

class _FsLiveRefreshState extends State<FsLiveRefresh> {
  late final AppLifecycleListener _lifecycle;
  late final Timer _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _visible = false,
      onShow: () {
        _visible = true;
        widget.onRefresh();
      },
    );
    _timer = Timer.periodic(FsLiveRefresh.every, (_) {
      if (_visible) widget.onRefresh();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
