import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'map_pin_spec.dart';
import 'map_pin_theme.dart';

/// Draws a [MapPinSpec] to PNG bytes. `Canvas` and `Picture.toImage` exist only
/// on the root isolate, so painting never goes through `compute`; the icon
/// cache is what keeps it off the hot path.
abstract final class MapPinPainter {
  static Size sizeFor(MapPinSpec spec) => switch (spec) {
    CompactPinSpec() => MapPinTheme.compactSize,
    ExpandedPinSpec() => Size(
      MapPinTheme.cardSize.width,
      MapPinTheme.cardSize.height +
          MapPinTheme.cardGap +
          MapPinTheme.cardPillSize.height,
    ),
    ClusterPinSpec(:final displayCount) => Size.square(
      displayCount.length > 2 ? 48 : 40,
    ),
  };

  /// The point of the bitmap that sits on the coordinate: the pill's dot, or
  /// the middle of a cluster bubble.
  static Offset anchorFor(MapPinSpec spec) {
    final size = sizeFor(spec);
    switch (spec) {
      case CompactPinSpec(:final isRtl):
        final dot = _Pill.compact.dotCenterX(size.width, isRtl);
        return Offset(dot / size.width, 0.5);
      case ExpandedPinSpec(:final isRtl):
        final pill = MapPinTheme.cardPillSize;
        final dot =
            (size.width - pill.width) / 2 +
            _Pill.card.dotCenterX(pill.width, isRtl);
        return Offset(
          dot / size.width,
          (size.height - pill.height / 2) / size.height,
        );
      case ClusterPinSpec():
        return const Offset(0.5, 0.5);
    }
  }

  /// [image] is the already decoded picture of an [ExpandedPinSpec]; without
  /// one the card keeps a plain placeholder.
  static Future<Uint8List> paint(
    MapPinSpec spec, {
    required MapPinTheme theme,
    required double devicePixelRatio,
    ui.Image? image,
  }) async {
    final size = sizeFor(spec);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(devicePixelRatio);
    switch (spec) {
      case CompactPinSpec():
        _pill(
          canvas,
          theme,
          _Pill.compact,
          Offset.zero & size,
          spec.label,
          spec.isRtl,
        );
      case ExpandedPinSpec():
        _card(canvas, theme, spec, image);
      case ClusterPinSpec():
        _cluster(canvas, theme, spec, size);
    }

    final picture = recorder.endRecording();
    final bitmap = await picture.toImage(
      (size.width * devicePixelRatio).ceil(),
      (size.height * devicePixelRatio).ceil(),
    );
    final bytes = await bitmap.toByteData(format: ui.ImageByteFormat.png);
    bitmap.dispose();
    picture.dispose();
    if (bytes == null) throw StateError('Map pin encoding failed');
    return bytes.buffer.asUint8List();
  }

  static void _cluster(
    Canvas canvas,
    MapPinTheme theme,
    ClusterPinSpec spec,
    Size size,
  ) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 2;
    canvas
      ..drawCircle(center.translate(0, 1), radius, _shadow(theme, 0.25))
      ..drawCircle(center, radius, Paint()..color = theme.accent)
      ..drawCircle(center, radius - 1, _stroke(theme.onAccent, 2));
    _text(
      canvas,
      spec.displayCount,
      Offset.zero & size,
      theme.style(12, theme.onAccent, FontWeight.w700),
      isRtl: false,
      direction: theme.textDirection,
      centered: true,
    );
  }

  static void _card(
    Canvas canvas,
    MapPinTheme theme,
    ExpandedPinSpec spec,
    ui.Image? image,
  ) {
    final card = Offset.zero & MapPinTheme.cardSize;
    final shape = RRect.fromRectAndRadius(
      card,
      const Radius.circular(MapPinTheme.cardRadius),
    );
    final picture = Rect.fromLTWH(
      0,
      0,
      card.width,
      MapPinTheme.cardImageHeight,
    );
    canvas
      ..drawRRect(shape.shift(const Offset(0, 2)), _shadow(theme, 0.2))
      ..save()
      ..clipRRect(shape)
      ..drawRRect(shape, Paint()..color = theme.surface);
    if (image == null) {
      canvas.drawRect(picture, Paint()..color = theme.border);
    } else {
      _cover(canvas, image, picture);
    }
    _text(
      canvas,
      spec.title,
      Rect.fromLTRB(6, picture.bottom, card.width - 6, card.bottom),
      theme.style(8, theme.secondaryText),
      isRtl: spec.isRtl,
      direction: theme.textDirection,
      centered: true,
    );
    canvas
      ..restore()
      ..drawRRect(shape, _stroke(theme.accent, 1));

    final pill = MapPinTheme.cardPillSize;
    _pill(
      canvas,
      theme,
      _Pill.card,
      Offset((card.width - pill.width) / 2, card.bottom + MapPinTheme.cardGap) &
          pill,
      spec.label,
      spec.isRtl,
    );
  }

  static void _pill(
    Canvas canvas,
    MapPinTheme theme,
    _Pill pill,
    Rect rect,
    String label,
    bool isRtl,
  ) {
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height / 2),
    );
    final dot = Offset(
      rect.left + pill.dotCenterX(rect.width, isRtl),
      rect.center.dy,
    );
    final radius = pill.dot / 2;
    canvas
      ..drawRRect(shape, _shadow(theme, 0.12))
      ..drawRRect(shape, Paint()..color = theme.surface)
      ..drawRRect(shape, _stroke(theme.border, 1))
      ..drawCircle(dot, radius, Paint()..color = theme.surface)
      ..drawCircle(dot, radius - 2, _stroke(theme.accent, 3));

    final textRect = isRtl
        ? Rect.fromLTRB(
            rect.left + pill.padding,
            rect.top,
            dot.dx - radius - pill.textGap,
            rect.bottom,
          )
        : Rect.fromLTRB(
            dot.dx + radius + pill.textGap,
            rect.top,
            rect.right - pill.padding,
            rect.bottom,
          );
    _text(
      canvas,
      label,
      textRect,
      theme.style(pill.fontSize, theme.text),
      isRtl: isRtl,
      direction: theme.textDirection,
    );
  }

  static void _text(
    Canvas canvas,
    String text,
    Rect rect,
    TextStyle style, {
    required bool isRtl,
    required TextDirection direction,
    bool centered = false,
  }) {
    if (text.isEmpty || rect.width <= 0) return;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: rect.width);
    final free = rect.width - painter.width;
    final dx = centered ? free / 2 : (isRtl ? free : 0.0);
    painter
      ..paint(
        canvas,
        Offset(rect.left + dx, rect.top + (rect.height - painter.height) / 2),
      )
      ..dispose();
  }

  static void _cover(Canvas canvas, ui.Image image, Rect target) {
    final source = Size(image.width.toDouble(), image.height.toDouble());
    final scale = math.max(
      target.width / source.width,
      target.height / source.height,
    );
    canvas
      ..save()
      ..clipRect(target)
      ..drawImageRect(
        image,
        Offset.zero & source,
        Rect.fromCenter(
          center: target.center,
          width: source.width * scale,
          height: source.height * scale,
        ),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  static Paint _shadow(MapPinTheme theme, double opacity) => Paint()
    ..color = theme.shadow.withValues(alpha: opacity)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;
}

/// Inner metrics of the two pill variants.
class _Pill {
  const _Pill(this.dot, this.padding, this.textGap, this.fontSize);

  static const compact = _Pill(18, 4, 6, 10);
  static const card = _Pill(14, 3, 4, 8);

  final double dot;
  final double padding;
  final double textGap;
  final double fontSize;

  /// The dot leads the text: left edge in LTR, right edge in RTL.
  double dotCenterX(double width, bool isRtl) =>
      isRtl ? width - padding - dot / 2 : padding + dot / 2;
}
