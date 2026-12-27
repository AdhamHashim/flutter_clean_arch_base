import 'dart:async';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/res/config_imports.dart';
import 'map_camera.dart';
import 'map_items_controller.dart';
import 'map_pin_theme.dart';

/// Builds the platform map. Replaced in widget tests.
typedef MapSurfaceBuilder = Widget Function(
  BuildContext context,
  Set<Marker> markers,
  ValueChanged<MapCamera> onCreated,
  VoidCallback onIdle,
  VoidCallback onBackgroundTap,
);

/// Clustered map of [items] with the selected item's card below it. Only the
/// marker set is rebuilt when data changes; the platform view stays.
class MapItemsView<T> extends StatefulWidget {
  const MapItemsView({
    super.key,
    required this.controller,
    required this.items,
    required this.initialTarget,
    required this.cardBuilder,
    this.surfaceBuilder,
  });

  /// Owned by the caller, which also disposes it.
  final MapItemsController<T> controller;
  final List<T> items;

  /// Shown until the camera fits the items.
  final LatLng initialTarget;
  final Widget Function(BuildContext context, T item) cardBuilder;
  final MapSurfaceBuilder? surfaceBuilder;

  @override
  State<MapItemsView<T>> createState() => _MapItemsViewState<T>();
}

class _MapItemsViewState<T> extends State<MapItemsView<T>> {
  MapItemsController<T> get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.setItems(widget.items));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.setStyle(
      MapPinTheme.of(context),
      MediaQuery.devicePixelRatioOf(context),
    );
  }

  @override
  void didUpdateWidget(MapItemsView<T> old) {
    super.didUpdateWidget(old);
    if (!identical(old.items, widget.items) ||
        old.controller != widget.controller) {
      unawaited(_controller.setItems(widget.items));
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ValueListenableBuilder<Set<Marker>>(
        valueListenable: _controller.markers,
        builder: (context, markers, _) => (widget.surfaceBuilder ?? _googleMap)(
          context,
          markers,
          (camera) => unawaited(_controller.attach(camera)),
          () => unawaited(_controller.refresh()),
          () => unawaited(_controller.select(null)),
        ),
      ),
      ValueListenableBuilder<T?>(
        valueListenable: _controller.selected,
        builder: (context, item, _) => item == null
            ? const SizedBox.shrink()
            : PositionedDirectional(
                start: AppPadding.pW16,
                end: AppPadding.pW16,
                bottom: AppPadding.pH16,
                child: SafeArea(
                  top: false,
                  child: widget.cardBuilder(context, item),
                ),
              ),
      ),
    ],
  );

  Widget _googleMap(
    BuildContext context,
    Set<Marker> markers,
    ValueChanged<MapCamera> onCreated,
    VoidCallback onIdle,
    VoidCallback onBackgroundTap,
  ) => GoogleMap(
    initialCameraPosition: CameraPosition(
      target: widget.initialTarget,
      zoom: 12,
    ),
    markers: markers,
    onMapCreated: (map) => onCreated(GoogleMapCamera(map)),
    onCameraIdle: onIdle,
    onTap: (_) => onBackgroundTap(),
    myLocationButtonEnabled: false,
    zoomControlsEnabled: false,
    mapToolbarEnabled: false,
    compassEnabled: false,
  );
}
