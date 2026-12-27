import 'package:flutter/widgets.dart';

import '../../../config/res/breakpoints.dart';

/// Centers [child] and stops it from stretching past [maxWidth].
///
/// Below [maxWidth] (every phone) it changes nothing.
class AppContentBound extends StatelessWidget {
  const AppContentBound({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.topCenter,
      // Without a height factor an Align takes all the height offered, which
      // is what a scaffold body wants and what a sliver child never offers.
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
