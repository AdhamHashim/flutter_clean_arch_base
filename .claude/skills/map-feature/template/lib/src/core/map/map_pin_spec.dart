import 'package:flutter/foundation.dart';

/// What to draw for one marker. Specs with the same [cacheKey] share a bitmap,
/// so the key holds every value that changes the picture and nothing else.
@immutable
sealed class MapPinSpec {
  const MapPinSpec();

  String get cacheKey;
}

/// Every unselected item: one short text in a pill, cheap to draw by hundreds.
final class CompactPinSpec extends MapPinSpec {
  const CompactPinSpec({required this.label, this.isRtl = false});

  final String label;
  final bool isRtl;

  @override
  String get cacheKey => 'compact|$isRtl|$label';
}

/// The selected item only: picture, title and label.
final class ExpandedPinSpec extends MapPinSpec {
  const ExpandedPinSpec({
    required this.title,
    required this.label,
    this.imageUrl = '',
    this.isRtl = false,
  });

  final String title;
  final String label;
  final String imageUrl;
  final bool isRtl;

  @override
  String get cacheKey => 'expanded|$isRtl|$title|$label|$imageUrl';
}

/// A bubble counting the items merged at this zoom.
final class ClusterPinSpec extends MapPinSpec {
  const ClusterPinSpec({required this.count});

  final int count;

  String get displayCount => count > 99 ? '99+' : '$count';

  @override
  String get cacheKey => 'cluster|$displayCount';
}
