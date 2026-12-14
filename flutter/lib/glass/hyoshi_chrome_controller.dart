import 'package:flutter/widgets.dart';

import 'glass_tokens.dart';

/// Collapses chrome on a deliberate vertical drag and expands it at the top.
///
/// Horizontal rows, programmatic scrolling and overscroll bounces must not
/// hide the navigation bar. Attach this to a `NotificationListener` around
/// the scrollable body.
class HyoshiChromeController extends ValueNotifier<bool> {
  HyoshiChromeController() : super(false);

  double _distance = 0;

  void expand() {
    _distance = 0;
    value = false;
  }

  bool handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollStartNotification ||
        notification is ScrollEndNotification) {
      _distance = 0;
      return false;
    }
    if (notification is! ScrollUpdateNotification) return false;

    final metrics = notification.metrics;
    if (metrics.pixels <= metrics.minScrollExtent + HyoshiGlassTokens.topEdge) {
      if (value) expand();
      return false;
    }
    if (metrics.outOfRange || notification.dragDetails == null) return false;

    final delta = notification.scrollDelta ?? 0;
    if (delta == 0) return false;
    if (_distance.sign != delta.sign) _distance = 0;
    _distance += delta;
    if (_distance >= HyoshiGlassTokens.collapseThreshold) {
      value = true;
      _distance = 0;
    }
    return false;
  }
}
