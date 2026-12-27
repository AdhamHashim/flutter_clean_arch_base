import 'package:flutter/widgets.dart';

/// Window widths and limits every layout decision is based on.
///
/// Decisions follow the *window*, not the device: an iPad in split view is a
/// compact window and must lay out like a phone.
abstract final class AppBreakpoints {
  /// Material 3: below this width the window is compact (phone layout).
  static const double medium = 600;

  /// Material 3: from this width the window is expanded.
  static const double expanded = 840;

  /// Widest a single column of content (form, details, settings) may grow.
  static const double contentMaxWidth = 640;

  /// Widest a multi-column screen (lists, grids) may grow.
  static const double wideContentMaxWidth = 1200;

  /// Widest a dialog may grow.
  static const double dialogMaxWidth = 560;

  /// Narrowest a column in a multi-column list may be.
  static const double minColumnWidth = 340;
}

enum WindowSizeClass { compact, medium, expanded }

extension WindowSizeContext on BuildContext {
  WindowSizeClass get windowSizeClass =>
      switch (MediaQuery.sizeOf(this).width) {
        < AppBreakpoints.medium => WindowSizeClass.compact,
        < AppBreakpoints.expanded => WindowSizeClass.medium,
        _ => WindowSizeClass.expanded,
      };

  bool get isCompactWindow => windowSizeClass == WindowSizeClass.compact;
}

/// How design tokens (`.w`, `.h`, `.r`, `.sp`) scale for a window.
abstract final class AppScale {
  /// The phone frame the designs are drawn on.
  static const Size phoneDesign = Size(375, 812);

  /// Tablets use one uniform factor. Scaling the phone frame to the tablet's
  /// width would blow every control up two or three times; tablets get more
  /// room, not bigger controls.
  static const double tablet = 1.15;

  /// The shortest side decides, so rotating a tablet never changes the scale.
  static bool isTablet(Size window) =>
      window.shortestSide >= AppBreakpoints.medium;

  static Size designSizeFor(Size window) =>
      isTablet(window) ? window / tablet : phoneDesign;
}
