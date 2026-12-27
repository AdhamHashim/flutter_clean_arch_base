import 'package:material_ui/material_ui.dart';

/// Pin colors and font, taken from the app theme so light, dark and brand
/// changes reach the map. Sizes come from the design: change them here.
@immutable
class MapPinTheme {
  const MapPinTheme({
    required this.surface,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.text,
    required this.secondaryText,
    required this.shadow,
    required this.textDirection,
    this.fontFamily,
  });

  factory MapPinTheme.of(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MapPinTheme(
      surface: colors.surface,
      border: colors.outlineVariant,
      accent: colors.primary,
      onAccent: colors.onPrimary,
      text: colors.onSurface,
      secondaryText: colors.onSurfaceVariant,
      shadow: colors.shadow,
      textDirection: Directionality.of(context),
      fontFamily: theme.textTheme.bodyMedium?.fontFamily,
    );
  }

  final Color surface;
  final Color border;
  final Color accent;
  final Color onAccent;
  final Color text;
  final Color secondaryText;
  final Color shadow;
  final String? fontFamily;
  final TextDirection textDirection;

  static const Size compactSize = Size(80, 24);
  static const Size cardSize = Size(68, 65);
  static const Size cardPillSize = Size(59, 19);
  static const double cardImageHeight = 46;
  static const double cardGap = 2;
  static const double cardRadius = 12;

  Size get expandedSize =>
      Size(cardSize.width, cardSize.height + cardGap + cardPillSize.height);

  TextStyle style(double size, Color color, [FontWeight? weight]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    color: color,
    fontWeight: weight ?? FontWeight.w600,
  );

  @override
  bool operator ==(Object other) =>
      other is MapPinTheme &&
      other.surface == surface &&
      other.border == border &&
      other.accent == accent &&
      other.onAccent == onAccent &&
      other.text == text &&
      other.secondaryText == secondaryText &&
      other.shadow == shadow &&
      other.fontFamily == fontFamily &&
      other.textDirection == textDirection;

  @override
  int get hashCode => Object.hash(
    surface,
    border,
    accent,
    onAccent,
    text,
    secondaryText,
    shadow,
    fontFamily,
    textDirection,
  );
}
