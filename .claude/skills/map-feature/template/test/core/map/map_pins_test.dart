import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_base/src/core/map/map_marker_icon_cache.dart';
import 'package:flutter_base/src/core/map/map_pin_painter.dart';
import 'package:flutter_base/src/core/map/map_pin_spec.dart';
import 'package:flutter_base/src/core/map/map_pin_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const theme = MapPinTheme(
  textDirection: TextDirection.ltr,
  surface: Colors.white,
  border: Colors.grey,
  accent: Colors.brown,
  onAccent: Colors.white,
  text: Colors.black,
  secondaryText: Colors.black54,
  shadow: Colors.black,
);

Future<(int, int)> sizeOf(MapPinSpec spec, {ui.Image? image}) async {
  final bytes = await MapPinPainter.paint(
    spec,
    theme: theme,
    devicePixelRatio: 3,
    image: image,
  );
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final directory = Platform.environment['MAP_PIN_DUMP'];
  if (directory != null) {
    File('$directory/${spec.cacheKey.hashCode}.png').writeAsBytesSync(bytes);
  }
  return (frame.image.width, frame.image.height);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('[M02-01] each pin kind paints at its own size', () async {
    expect(await sizeOf(const CompactPinSpec(label: '250 SAR')), (240, 72));
    expect(
      await sizeOf(
        const ExpandedPinSpec(title: 'فندق', label: '250', isRtl: true),
      ),
      (204, 258),
    );
    expect(await sizeOf(const ClusterPinSpec(count: 7)), (120, 120));
    expect(await sizeOf(const ClusterPinSpec(count: 300)), (144, 144));
    expect(const ClusterPinSpec(count: 300).displayCount, '99+');
  });

  test('[M02-01] the anchor is the dot, mirrored in Arabic', () {
    final ltr = MapPinPainter.anchorFor(const CompactPinSpec(label: 'a'));
    final rtl = MapPinPainter.anchorFor(
      const CompactPinSpec(label: 'a', isRtl: true),
    );
    expect(ltr.dx, closeTo(13 / 80, 1e-9));
    expect(rtl.dx, closeTo(1 - ltr.dx, 1e-9));
    expect(
      MapPinPainter.anchorFor(const ClusterPinSpec(count: 2)),
      const Offset(0.5, 0.5),
    );
  });

  test('[M02-02] a pin is painted once per look, within a bound', () async {
    final cache = MapMarkerIconCache(capacity: 2);
    Future<Object> get(String label) => cache.resolve(
      CompactPinSpec(label: label),
      theme: theme,
      devicePixelRatio: 2,
    );
    final first = get('a');
    expect(identical(get('a'), first), isTrue);
    expect(identical(await get('a'), await first), isTrue);
    await get('b');
    await get('c');
    expect(cache.length, 2);
  });

  test('[M02-03] a broken picture still gives a pin and is retried', () async {
    var loads = 0;
    final cache = MapMarkerIconCache(
      loadImage: (_, _) async {
        loads++;
        return null;
      },
    );
    const spec = ExpandedPinSpec(
      title: 't',
      label: 'l',
      imageUrl: 'https://x/y',
    );
    Future<Object> get() =>
        cache.resolve(spec, theme: theme, devicePixelRatio: 2);
    expect(await get(), isNotNull);
    expect(cache.length, 0);
    await get();
    expect(loads, 2);
  });
}
