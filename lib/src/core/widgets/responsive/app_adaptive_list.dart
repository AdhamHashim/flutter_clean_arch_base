import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../config/res/breakpoints.dart';

/// A lazy list that becomes two or more columns when the window is wide.
///
/// Rows keep the natural height of their items, so no aspect ratio has to be
/// guessed and large text never overflows.
class AppAdaptiveList extends StatelessWidget {
  const AppAdaptiveList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.spacing,
    this.controller,
    this.padding,
    this.physics,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double spacing;
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;

  static int columnsFor(double width) => width < AppBreakpoints.medium
      ? 1
      : math.max(1, width ~/ AppBreakpoints.minColumnWidth);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = columnsFor(constraints.maxWidth);
        return ListView.separated(
          controller: controller,
          padding: padding,
          physics: physics,
          itemCount: (itemCount / columns).ceil(),
          separatorBuilder: (_, _) => SizedBox(height: spacing),
          itemBuilder: (context, row) {
            final first = row * columns;
            if (columns == 1) return itemBuilder(context, first);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: spacing,
              children: [
                for (var i = first; i < first + columns; i++)
                  Expanded(
                    child: i < itemCount
                        ? itemBuilder(context, i)
                        : const SizedBox.shrink(),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
