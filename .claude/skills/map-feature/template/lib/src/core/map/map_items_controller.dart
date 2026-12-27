import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'map_camera.dart';
import 'map_clustering.dart';
import 'map_marker_icon_cache.dart';
import 'map_pin_painter.dart';
import 'map_pin_spec.dart';
import 'map_pin_theme.dart';

/// Turns any list of items into clustered markers. One per map screen.
///
/// Clustering runs when the items change or the camera comes to rest, never on
/// camera move. Selecting only redraws from the last clustering.
class MapItemsController<T> {
  MapItemsController({
    required this.idOf,
    required this.latOf,
    required this.lngOf,
    required this.compactSpecOf,
    required this.expandedSpecOf,
    this.onSameSpot,
    this.isolateThreshold = kMapIsolateThreshold,
    MapMarkerIconCache? icons,
  }) : _icons = icons ?? MapMarkerIconCache.instance;

  /// Stable unique id of an item.
  final Object Function(T item) idOf;
  final double Function(T item) latOf;
  final double Function(T item) lngOf;
  final MapPinSpec Function(T item) compactSpecOf;
  final MapPinSpec Function(T item) expandedSpecOf;

  /// A bubble whose items share one spot was tapped: list them.
  ValueChanged<List<T>>? onSameSpot;
  final int isolateThreshold;
  final MapMarkerIconCache _icons;

  final ValueNotifier<Set<Marker>> markers = ValueNotifier(const {});
  final ValueNotifier<T?> selected = ValueNotifier(null);

  MapCamera? _camera;
  MapPinTheme? _theme;
  double _pixelRatio = 1;
  List<T> _items = const [];

  /// The items of the last clustering; [_groups] indexes into this list.
  List<T> _clustered = const [];
  List<MapClusterGroup> _groups = const [];
  int _clusterRun = 0;
  int _drawRun = 0;
  bool _fitted = false;
  bool _disposed = false;

  List<T> get items => _items;

  /// Colors and density of the pins; redraws when they change.
  void setStyle(MapPinTheme theme, double devicePixelRatio) {
    if (theme == _theme && devicePixelRatio == _pixelRatio) return;
    _theme = theme;
    _pixelRatio = devicePixelRatio <= 0 ? 1 : devicePixelRatio;
    unawaited(_draw());
  }

  Future<void> attach(MapCamera camera) async {
    _camera = camera;
    await refresh();
  }

  /// Call when the list really changes. The selection survives by id.
  Future<void> setItems(List<T> items) async {
    _items = [
      for (final item in items)
        if (_hasPosition(item)) item,
    ];
    final current = selected.value;
    if (current != null) selected.value = _byId(idOf(current));
    await refresh();
  }

  /// Wire to `onCameraIdle`.
  Future<void> refresh() async {
    await _fitOnce();
    await _cluster();
  }

  Future<void> select(T? item) async {
    if (_disposed || identical(selected.value, item)) return;
    selected.value = item;
    await _draw();
  }

  /// Moves the camera so every item is visible.
  Future<void> fitAll() async {
    final camera = _camera;
    if (camera == null || _items.isEmpty) return;
    final first = LatLng(latOf(_items.first), lngOf(_items.first));
    var south = first.latitude;
    var north = south;
    var west = first.longitude;
    var east = west;
    for (final item in _items) {
      south = math.min(south, latOf(item));
      north = math.max(north, latOf(item));
      west = math.min(west, lngOf(item));
      east = math.max(east, lngOf(item));
    }
    if (south == north && west == east) {
      await camera.showPoint(first, 14);
    } else {
      await camera.showBounds(_box(south, west, north, east), 80);
    }
  }

  void dispose() {
    _disposed = true;
    _camera = null;
    markers.dispose();
    selected.dispose();
  }

  bool _hasPosition(T item) {
    final lat = latOf(item);
    final lng = lngOf(item);
    // NaN fails both comparisons; (0, 0) is the usual "missing" value.
    return lat.abs() <= 90 && lng.abs() <= 180 && (lat != 0 || lng != 0);
  }

  T? _byId(Object id) {
    for (final item in _items) {
      if (idOf(item) == id) return item;
    }
    return null;
  }

  Future<void> _fitOnce() async {
    if (_fitted || _camera == null || _items.isEmpty) return;
    _fitted = true;
    try {
      await fitAll();
    } on Object {
      // Android throws until the map has a size; the next idle retries.
      _fitted = false;
    }
  }

  Future<void> _cluster() async {
    final run = ++_clusterRun;
    final camera = _camera;
    if (camera == null || _disposed) return;
    final items = _items;

    var groups = const <MapClusterGroup>[];
    if (items.isNotEmpty) {
      final LatLngBounds region;
      final double zoom;
      try {
        region = await camera.visibleRegion();
        zoom = await camera.zoomLevel();
      } on Object {
        return; // Not laid out yet; the next idle retries.
      }
      groups = await clusterAdaptive(
        MapClusterRequest(
          lats: Float64List.fromList([for (final e in items) latOf(e)]),
          lngs: Float64List.fromList([for (final e in items) lngOf(e)]),
          zoom: zoom,
          south: region.southwest.latitude,
          west: region.southwest.longitude,
          north: region.northeast.latitude,
          east: region.northeast.longitude,
        ),
        isolateThreshold: isolateThreshold,
      );
    }
    if (run != _clusterRun || _disposed) return;
    _clustered = items;
    _groups = groups;
    await _draw();
  }

  Future<void> _draw() async {
    final run = ++_drawRun;
    final theme = _theme;
    if (theme == null || _disposed) return;
    final built = await Future.wait([
      for (final group in _groups)
        group.isSingle
            ? _itemMarker(_clustered[group.indices.first], theme)
            : _clusterMarker(group, _clustered, theme),
    ]);
    // A newer selection or clustering wins over this one.
    if (run != _drawRun || _disposed) return;
    markers.value = built.toSet();
  }

  Future<Marker> _itemMarker(T item, MapPinTheme theme) {
    final id = idOf(item);
    final current = selected.value;
    final isSelected = current != null && idOf(current) == id;
    return _marker(
      id: 'item-$id',
      position: LatLng(latOf(item), lngOf(item)),
      spec: isSelected ? expandedSpecOf(item) : compactSpecOf(item),
      theme: theme,
      zIndex: isSelected ? 2 : 0,
      onTap: () => unawaited(select(item)),
    );
  }

  Future<Marker> _clusterMarker(
    MapClusterGroup group,
    List<T> items,
    MapPinTheme theme,
  ) {
    final members = [for (final i in group.indices) items[i]];
    return _marker(
      id: 'cluster-${idOf(members.first)}-${group.count}',
      position: LatLng(group.lat, group.lng),
      spec: ClusterPinSpec(count: group.count),
      theme: theme,
      zIndex: 1,
      onTap: () => unawaited(_openCluster(group, members)),
    );
  }

  Future<Marker> _marker({
    required String id,
    required LatLng position,
    required MapPinSpec spec,
    required MapPinTheme theme,
    required int zIndex,
    required VoidCallback onTap,
  }) async => Marker(
    markerId: MarkerId(id),
    position: position,
    icon: await _icons.resolve(
      spec,
      theme: theme,
      devicePixelRatio: _pixelRatio,
    ),
    anchor: MapPinPainter.anchorFor(spec),
    zIndexInt: zIndex,
    consumeTapEvents: true,
    onTap: onTap,
  );

  Future<void> _openCluster(MapClusterGroup group, List<T> members) async {
    final camera = _camera;
    if (camera == null) return;
    if (group.isUnsplittable) {
      onSameSpot?.call(members);
      return;
    }
    try {
      await camera.showBounds(
        _box(group.south, group.west, group.north, group.east),
        60,
      );
    } on Object {
      // The map lost its size mid-gesture; the user can tap again.
    }
  }

  LatLngBounds _box(double south, double west, double north, double east) =>
      LatLngBounds(
        southwest: LatLng(south, west),
        northeast: LatLng(north, east),
      );
}
