import 'package:flutter_base/src/core/map/map_items_controller.dart';
import 'package:flutter_base/src/core/map/map_items_view.dart';
import 'package:flutter_base/src/core/map/map_marker_icon_cache.dart';
import 'package:flutter_base/src/core/map/map_pin_spec.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_camera.dart';
import 'map_pins_test.dart' show theme;

typedef Place = ({String id, double lat, double lng});

const Place a = (id: 'a', lat: 30.0, lng: 31.0);
const Place b = (id: 'b', lat: 30.5, lng: 31.5);
const Place twinA = (id: 't1', lat: 29.5, lng: 30.5);
const Place twinB = (id: 't2', lat: 29.5, lng: 30.5);

MapItemsController<Place> build({ValueChanged<List<Place>>? onSameSpot}) =>
    MapItemsController<Place>(
      idOf: (p) => p.id,
      latOf: (p) => p.lat,
      lngOf: (p) => p.lng,
      compactSpecOf: (p) => CompactPinSpec(label: p.id),
      expandedSpecOf: (p) => ExpandedPinSpec(title: p.id, label: p.id),
      onSameSpot: onSameSpot,
      icons: MapMarkerIconCache(),
    )..setStyle(theme, 1);

Marker marker(MapItemsController<Place> c, String id) =>
    c.markers.value.singleWhere((m) => m.markerId.value == id);

Set<String> ids(MapItemsController<Place> c) => {
  for (final m in c.markers.value) m.markerId.value,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('[M03-06] items without real coordinates are left out', () async {
    final controller = build();
    await controller.attach(FakeCamera());
    await controller.setItems([
      a,
      (id: 'zero', lat: 0, lng: 0),
      (id: 'nan', lat: double.nan, lng: 31),
      (id: 'far', lat: 95, lng: 31),
    ]);
    expect(ids(controller), {'item-a'});
  });

  test('[M03-02] a slow older pass never overwrites a newer one', () async {
    final controller = build();
    await controller.attach(FakeCamera());
    final older = controller.setItems([a]);
    final newer = controller.setItems([b]);
    await Future.wait([older, newer]);
    expect(ids(controller), {'item-b'});
  });

  test('[M03-02] quick selections end with only the last expanded', () async {
    final controller = build();
    await controller.attach(FakeCamera());
    await controller.setItems([a, b]);
    final first = controller.select(a);
    final second = controller.select(b);
    await Future.wait([first, second]);
    expect(marker(controller, 'item-a').zIndexInt, 0);
    expect(marker(controller, 'item-b').zIndexInt, 2);
  });

  test('[M03-03] the selection survives a refreshed list by id', () async {
    final controller = build();
    await controller.attach(FakeCamera());
    await controller.setItems([a, b]);
    await controller.select(a);
    await controller.setItems([(id: 'a', lat: 30.1, lng: 31.1)]);
    expect(controller.selected.value?.lat, 30.1);
    await controller.setItems([b]);
    expect(controller.selected.value, isNull);
  });

  test('[M03-04] a cluster tap zooms to its members', () async {
    final camera = FakeCamera()..zoom = 3;
    final controller = build();
    await controller.attach(camera);
    await controller.setItems([a, b]);
    camera.bounds.clear();
    marker(controller, 'cluster-a-2').onTap!();
    await Future<void>.delayed(Duration.zero);
    expect(camera.bounds.single.northeast, const LatLng(30.5, 31.5));
  });

  test('[M03-04] items on one spot are listed instead of zoomed', () async {
    final camera = FakeCamera();
    List<Place>? listed;
    final controller = build(onSameSpot: (items) => listed = items);
    await controller.attach(camera);
    await controller.setItems([twinA, twinB]);
    marker(controller, 'cluster-t1-2').onTap!();
    await Future<void>.delayed(Duration.zero);
    expect(listed, [twinA, twinB]);
  });

  test('[M03-05] the camera fits once, after the map has a size', () async {
    final camera = FakeCamera()..notLaidOut = true;
    final controller = build();
    await controller.attach(camera);
    await controller.setItems([a, b]);
    expect(camera.bounds, isEmpty);
    camera.notLaidOut = false;
    await controller.refresh();
    await controller.refresh();
    expect(camera.bounds, hasLength(1));
    expect(ids(controller), {'item-a', 'item-b'});
  });

  testWidgets('[M03-01] [M03-03] idle reclusters, the card follows the pin', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final camera = FakeCamera();
    final controller = build();
    addTearDown(controller.dispose);
    late VoidCallback idle;
    late VoidCallback tapMap;
    var created = false;
    Future<void> settle() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
    }

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: MapItemsView<Place>(
            controller: controller,
            items: const [a, b],
            initialTarget: const LatLng(30, 31),
            cardBuilder: (_, place) => Text('card ${place.id}'),
            surfaceBuilder: (_, markers, onCreated, onIdle, onBackgroundTap) {
              idle = onIdle;
              tapMap = onBackgroundTap;
              if (!created) {
                created = true;
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onCreated(camera),
                );
              }
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    await settle();
    final reads = camera.regionReads;
    await settle();
    expect(camera.regionReads, reads, reason: 'no work while idle');
    idle();
    await settle();
    expect(camera.regionReads, reads + 1);

    await tester.runAsync(() async => marker(controller, 'item-a').onTap!());
    await settle();
    expect(find.text('card a'), findsOneWidget);
    tapMap();
    await settle();
    expect(find.text('card a'), findsNothing);
  });
}
