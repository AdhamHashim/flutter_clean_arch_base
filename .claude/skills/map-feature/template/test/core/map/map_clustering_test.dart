import 'dart:typed_data';

import 'package:flutter_base/src/core/map/map_clustering.dart';
import 'package:flutter_test/flutter_test.dart';

MapClusterRequest request(
  List<(double, double)> points, {
  double zoom = 10,
  double south = 29,
  double west = 30,
  double north = 31,
  double east = 32,
}) => MapClusterRequest(
  lats: Float64List.fromList([for (final p in points) p.$1]),
  lngs: Float64List.fromList([for (final p in points) p.$2]),
  zoom: zoom,
  south: south,
  west: west,
  north: north,
  east: east,
);

List<int> counts(List<MapClusterGroup> groups) =>
    [for (final g in groups) g.count]..sort();

void main() {
  test('[M01-01] neighbours merge, distant items stay apart', () {
    final groups = clusterItems(
      request([(30.0, 31.0), (30.0001, 31.0001), (30.5, 31.5)]),
    );
    expect(counts(groups), [1, 2]);
    final pair = groups.firstWhere((g) => !g.isSingle);
    expect(pair.lat, closeTo(30.00005, 1e-9));
    expect((pair.south, pair.north), (30.0, 30.0001));
  });

  test('[M01-01] zooming in splits a cluster', () {
    final near = [(30.0, 31.0), (30.001, 31.001)];
    expect(counts(clusterItems(request(near, zoom: 8))), [2]);
    expect(counts(clusterItems(request(near, zoom: 18))), [1, 1]);
  });

  test('[M01-02] the background isolate returns the inline result', () async {
    final many = request([
      for (var i = 0; i < 500; i++)
        (29 + (i % 50) * 0.04, 30 + (i % 37) * 0.05),
    ]);
    final inline = clusterItems(many);
    final isolated = await clusterAdaptive(many, isolateThreshold: 1);
    expect(
      [for (final g in isolated) g.indices],
      [for (final g in inline) g.indices],
    );
    expect(inline.expand((g) => g.indices).toSet(), hasLength(500));
  });

  test('[M01-03] off-screen items are culled, edge items are kept', () {
    final groups = clusterItems(
      request([(30, 31), (30, 32.3), (30, 40), (45, 31)]),
    );
    expect(groups.expand((g) => g.indices).toList()..sort(), [0, 1]);
  });

  test('[M01-03] a region across the antimeridian keeps both sides', () {
    final groups = clusterItems(
      request(
        [(0, 179.9), (0, -179.9), (0, 0)],
        south: -1,
        north: 1,
        west: 179,
        east: -179,
      ),
    );
    expect(groups.expand((g) => g.indices).toList()..sort(), [0, 1]);
  });

  test('[M01-03] the poles do not break the projection', () {
    final groups = clusterItems(
      request(
        [(90, 0), (-90, 0)],
        south: -90,
        north: 90,
        west: -180,
        east: 180,
      ),
    );
    expect(counts(groups), [1, 1]);
  });
}
