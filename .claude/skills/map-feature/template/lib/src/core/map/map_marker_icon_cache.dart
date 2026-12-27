import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'map_pin_painter.dart';
import 'map_pin_spec.dart';
import 'map_pin_theme.dart';

/// Returns the decoded picture, or null when it cannot be shown.
typedef MapImageLoader = Future<ui.Image?> Function(String url, int width);

/// Paints each distinct pin once and hands the same [BitmapDescriptor] back, so
/// unchanged markers are not sent to the platform again.
class MapMarkerIconCache {
  MapMarkerIconCache({
    this.capacity = 400,
    this.loadImage = loadNetworkMapImage,
  });

  static final MapMarkerIconCache instance = MapMarkerIconCache();

  /// Oldest icons are dropped past this, so long sessions stay bounded.
  final int capacity;
  final MapImageLoader loadImage;

  final Map<(String, double, MapPinTheme), Future<BitmapDescriptor>> _icons =
      {};

  int get length => _icons.length;

  Future<BitmapDescriptor> resolve(
    MapPinSpec spec, {
    required MapPinTheme theme,
    required double devicePixelRatio,
  }) {
    final key = (spec.cacheKey, devicePixelRatio, theme);
    final cached = _icons.remove(key);
    if (cached != null) return _icons[key] = cached;

    final icon = _paint(key, spec, theme, devicePixelRatio);
    _icons[key] = icon;
    if (_icons.length > capacity) _icons.remove(_icons.keys.first);
    return icon;
  }

  void clear() => _icons.clear();

  Future<BitmapDescriptor> _paint(
    (String, double, MapPinTheme) key,
    MapPinSpec spec,
    MapPinTheme theme,
    double devicePixelRatio,
  ) async {
    var complete = false;
    try {
      ui.Image? image;
      final url = spec is ExpandedPinSpec ? spec.imageUrl : '';
      if (url.isNotEmpty) {
        final width = (MapPinTheme.cardSize.width * devicePixelRatio).round();
        image = await loadImage(url, width);
      }
      final bytes = await MapPinPainter.paint(
        spec,
        theme: theme,
        devicePixelRatio: devicePixelRatio,
        image: image,
      );
      complete = url.isEmpty || image != null;
      image?.dispose();
      return BitmapDescriptor.bytes(bytes, imagePixelRatio: devicePixelRatio);
    } finally {
      // A failed paint or a missing picture is tried again next time. The
      // await lets `resolve` store the entry before it is removed.
      await null;
      if (!complete) unawaited(_icons.remove(key));
    }
  }
}

/// Loads through the same disk cache as the app's cards. The caller owns the
/// returned image.
Future<ui.Image?> loadNetworkMapImage(String url, int width) async {
  final stream = ResizeImage(
    CachedNetworkImageProvider(url),
    width: width,
  ).resolve(ImageConfiguration.empty);
  final result = Completer<ui.Image?>();
  final listener = ImageStreamListener(
    (info, _) {
      if (!result.isCompleted) result.complete(info.image.clone());
      info.dispose();
    },
    onError: (_, _) {
      if (!result.isCompleted) result.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    return await result.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => null,
    );
  } finally {
    stream.removeListener(listener);
  }
}
