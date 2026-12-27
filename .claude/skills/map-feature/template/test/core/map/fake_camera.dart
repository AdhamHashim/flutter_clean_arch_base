import 'package:flutter_base/src/core/map/map_camera.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class FakeCamera implements MapCamera {
  LatLngBounds region = LatLngBounds(
    southwest: const LatLng(29, 30),
    northeast: const LatLng(31, 32),
  );
  double zoom = 10;
  bool notLaidOut = false;
  int regionReads = 0;
  final bounds = <LatLngBounds>[];
  final points = <LatLng>[];

  @override
  Future<LatLngBounds> visibleRegion() async {
    if (notLaidOut) throw StateError('no size');
    regionReads++;
    return region;
  }

  @override
  Future<double> zoomLevel() async => zoom;

  @override
  Future<void> showBounds(LatLngBounds value, double padding) async {
    if (notLaidOut) throw StateError('no size');
    bounds.add(value);
  }

  @override
  Future<void> showPoint(LatLng value, double zoom) async => points.add(value);
}
