import 'package:flutter/animation.dart';

/// A curved view of a route animation that owns no listener.
///
/// Route transition builders run many times per route, and a
/// [CurvedAnimation] created there is never disposed. This reads the parent
/// each time and keeps [CurvedAnimation]'s rule that a transition reversed
/// half way keeps its curve.
class RouteCurve extends Animation<double>
    with AnimationWithParentMixin<double> {
  RouteCurve({
    required this.parent,
    required this.curve,
    required this.reverseCurve,
  });

  @override
  final Animation<double> parent;
  final Curve curve;
  final Curve reverseCurve;
  AnimationStatus? _direction;

  @override
  double get value {
    final status = parent.status;
    if (status.isAnimating) {
      _direction ??= status;
    } else {
      _direction = null;
    }
    final active = (_direction ?? status) == AnimationStatus.reverse
        ? reverseCurve
        : curve;
    final t = parent.value;
    return t == 0 || t == 1 ? t : active.transform(t);
  }
}
