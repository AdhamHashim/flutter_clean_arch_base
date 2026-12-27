import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// From this many items on, clustering moves to a background isolate. Below it,
/// spawning the isolate costs more than the grid math.
const int kMapIsolateThreshold = 80;

/// One marker's worth of items: a single item, or neighbours merged into a bubble.
class MapClusterGroup {
  const MapClusterGroup({
    required this.indices,
    required this.lat,
    required this.lng,
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  /// Positions of the members in the request's [MapClusterRequest.lats].
  final List<int> indices;

  /// Centroid, where the marker is drawn.
  final double lat;
  final double lng;

  /// Box around the members, used to zoom in until the bubble splits.
  final double south;
  final double west;
  final double north;
  final double east;

  int get count => indices.length;
  bool get isSingle => indices.length == 1;

  /// Members share (almost) one spot, so zooming can never separate them.
  bool get isUnsplittable =>
      !isSingle && north - south < 0.00002 && east - west < 0.00002;
}

/// Primitives only: this whole object is copied into a background isolate, so
/// no `LatLng`, closure, context or singleton may be added to it.
class MapClusterRequest {
  const MapClusterRequest({
    required this.lats,
    required this.lngs,
    required this.zoom,
    required this.south,
    required this.west,
    required this.north,
    required this.east,
    this.clusterRadiusPx = 80,
    this.viewportPadding = 0.25,
  });

  final Float64List lats;
  final Float64List lngs;
  final double zoom;

  /// The visible region. [west] is greater than [east] across the antimeridian.
  final double south;
  final double west;
  final double north;
  final double east;

  /// Grid cell size on screen; matches the compact pin's width.
  final double clusterRadiusPx;

  /// Extra margin around the screen so edge pins do not pop in during a pan.
  final double viewportPadding;
}

/// Grid clustering in Web-Mercator pixels of the items inside the viewport.
/// Top level and pure, so `compute` can run it.
List<MapClusterGroup> clusterItems(MapClusterRequest request) {
  final latPad = (request.north - request.south) * request.viewportPadding;
  var lngSpan = request.east - request.west;
  if (lngSpan < 0) lngSpan += 360;
  final lngPad = lngSpan * request.viewportPadding;
  final minLat = request.south - latPad;
  final maxLat = request.north + latPad;
  final minLng = request.west - lngPad;
  final paddedSpan = lngSpan + 2 * lngPad;

  final worldPx = 256.0 * math.pow(2, request.zoom);
  final cells = <(int, int), List<int>>{};
  for (var i = 0; i < request.lats.length; i++) {
    final lat = request.lats[i];
    final lng = request.lngs[i];
    if (lat < minLat || lat > maxLat) continue;
    // Dart's % is never negative, which also covers the antimeridian.
    if (paddedSpan < 360 && (lng - minLng) % 360 > paddedSpan) continue;

    // Mercator is infinite at the poles.
    final sinLat = math.sin(lat * math.pi / 180).clamp(-0.9999, 0.9999);
    final x = (lng + 180) / 360;
    final y = 0.5 - math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi);
    final cell = (
      (x * worldPx / request.clusterRadiusPx).floor(),
      (y * worldPx / request.clusterRadiusPx).floor(),
    );
    (cells[cell] ??= <int>[]).add(i);
  }

  return [for (final indices in cells.values) _group(request, indices)];
}

MapClusterGroup _group(MapClusterRequest request, List<int> indices) {
  var sumLat = 0.0;
  var sumLng = 0.0;
  var south = double.infinity;
  var west = double.infinity;
  var north = double.negativeInfinity;
  var east = double.negativeInfinity;
  for (final i in indices) {
    final lat = request.lats[i];
    final lng = request.lngs[i];
    sumLat += lat;
    sumLng += lng;
    south = math.min(south, lat);
    north = math.max(north, lat);
    west = math.min(west, lng);
    east = math.max(east, lng);
  }
  return MapClusterGroup(
    indices: indices,
    lat: sumLat / indices.length,
    lng: sumLng / indices.length,
    south: south,
    west: west,
    north: north,
    east: east,
  );
}

/// The only entry point screens use: inline for few items, `compute` for many.
Future<List<MapClusterGroup>> clusterAdaptive(
  MapClusterRequest request, {
  int isolateThreshold = kMapIsolateThreshold,
}) async => request.lats.length >= isolateThreshold
    ? compute(clusterItems, request)
    : clusterItems(request);
