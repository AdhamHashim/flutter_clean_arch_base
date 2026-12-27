import 'package:google_maps_flutter/google_maps_flutter.dart';

/// The four camera calls the map logic needs, so it runs in tests without the
/// platform view. All of them may throw until the map has a size.
abstract interface class MapCamera {
  Future<LatLngBounds> visibleRegion();
  Future<double> zoomLevel();
  Future<void> showBounds(LatLngBounds bounds, double padding);
  Future<void> showPoint(LatLng point, double zoom);
}

class GoogleMapCamera implements MapCamera {
  const GoogleMapCamera(this.controller);

  final GoogleMapController controller;

  @override
  Future<LatLngBounds> visibleRegion() => controller.getVisibleRegion();

  @override
  Future<double> zoomLevel() => controller.getZoomLevel();

  @override
  Future<void> showBounds(LatLngBounds bounds, double padding) =>
      controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, padding));

  @override
  Future<void> showPoint(LatLng point, double zoom) =>
      controller.animateCamera(CameraUpdate.newLatLngZoom(point, zoom));
}
