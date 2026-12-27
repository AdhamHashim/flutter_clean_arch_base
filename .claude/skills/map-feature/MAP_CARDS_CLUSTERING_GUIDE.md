# دليل عام: عرض الكاردات على الخريطة + الـ Clustering + الـ Isolate

> **الهدف من هذا الملف:** خطة تنفيذية كاملة، قابلة لإعادة الاستخدام في **أي مشروع Flutter** يحتاج يعرض "كاردات" (فنادق، عقارات، مطاعم، سيارات توصيل، متاجر...) كـ **Markers** على خريطة Google Maps — مع **clustering** ذكي، **caching** للأيقونات، و**isolate** للأداء لما عدد العناصر يكبر.
>
> هذا الملف مبني على تنفيذ فعلي وشغّال في مشروع `reserve-places` (فيتشر `hotel_map`) — الكود هنا هو نفس الكود المنفذ لكن **معمم (generic)** بحيث تقدر تنسخه لمشروع تاني بأقل تعديل.

---

## 0. ملخص تنفيذي (TL;DR)

المعمارية مبنية على **6 طبقات منفصلة، كل واحدة بمسؤولية واحدة**:

```
┌─────────────────────────────────────────────────────────────────┐
│ 1. Clustering Engine   → دالة pure + isolate-safe تجمع النقاط    │
│    (map_clustering.dart)  القريبة من بعض في "cluster" واحد        │
├─────────────────────────────────────────────────────────────────┤
│ 2. Pin Spec + Painter  → يحوّل كل عنصر إلى "وصفة رسم" ثم يرسمها   │
│    (map_pin_spec.dart)    كـ bitmap عبر dart:ui (Canvas)          │
├─────────────────────────────────────────────────────────────────┤
│ 3. Icon Cache          → يخزّن الـ bitmaps المرسومة عشان ميعدش    │
│    (map_marker_icon_cache.dart) يرسم نفس الـ pin مرتين             │
├─────────────────────────────────────────────────────────────────┤
│ 4. GoogleMap Wrapper   → widget بسيط يغلف GoogleMap ويدير         │
│    (app_google_map_view.dart) الـ camera/zoom الابتدائي            │
├─────────────────────────────────────────────────────────────────┤
│ 5. MapViewController   → "المايسترو": يقرأ الـ viewport، يستدعي    │
│    (map_cards_view_controller.dart) الـ clustering، يبني الـ Markers  │
├─────────────────────────────────────────────────────────────────┤
│ 6. Screen/Body Wiring  → يربط الكل بالـ Bloc/State management     │
│    (map_section.dart)     بتاع مشروعك (Bloc/Cubit/Provider/Riverpod)│
└─────────────────────────────────────────────────────────────────┘
```

**القاعدة الذهبية للأداء:** الخريطة نفسها (`GoogleMap` widget) **لا تُعاد بناؤها أبداً** بسبب تغييرات الـ state — فقط الـ `Set<Marker>` بتاعها يتغيّر عبر `ValueNotifier`. الخريطة الأصلية (native platform view) باهظة الثمن في إعادة الإنشاء، رخيصة في تحديث الـ markers.

**القاعدة الذهبية للـ Isolate:** الـ clustering بيشتغل على الـ main isolate لحد عتبة معيّنة (مثلاً 80 عنصر)، وبعدها بيتحوّل لـ background isolate عبر `compute()`. السبب: تكلفة فتح isolate جديد (~1-3ms) أعلى من تكلفة حساب الـ grid لعدد صغير من العناصر.

---

## 1. المتطلبات (Dependencies & Platform Setup)

### 1.1 — `pubspec.yaml`

```yaml
dependencies:
  google_maps_flutter: ^2.17.1
  # لو محتاج موقع المستخدم الحالي:
  # geolocator: ^13.0.0
```

### 1.2 — Android (`android/app/src/main/AndroidManifest.xml`)

```xml
<application ...>
    <meta-data
        android:name="com.google.android.geo.API_KEY"
        android:value="YOUR_GOOGLE_MAPS_API_KEY" />
</application>
```

### 1.3 — iOS (`ios/Runner/AppDelegate.swift`)

```swift
import UIKit
import Flutter
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

> **ملاحظة:** لازم مفتاحين منفصلين غالباً — واحد لـ Android وواحد لـ iOS — من [Google Cloud Console](https://console.cloud.google.com/) مع تفعيل "Maps SDK for Android" و"Maps SDK for iOS".

### 1.4 — بنية الملفات المقترحة (Portable — أي مشروع)

```
lib/core/map/                                  ← أو lib/src/core/widgets/map_widgets/ حسب معماريتك
├── app_google_map_view.dart                   ← الـ GoogleMap wrapper (بدون clustering — للاستخدام العام)
├── map_clustering.dart                        ← الـ clustering engine (pure, isolate-safe)
└── marker_icons/
    ├── map_pin_spec.dart                      ← sealed classes لأنواع الـ pins
    ├── card_pin_painter.dart                  ← يرسم كل نوع pin كـ bitmap
    └── map_marker_icon_cache.dart             ← الـ cache

lib/features/<feature>/presentation/
├── controllers/<feature>_map_view_controller.dart   ← المايسترو الخاص بالفيتشر
├── widgets/<feature>_map_section.dart               ← الـ widget اللي بيجمع كل حاجة
```

---

## 2. الطبقة 1 — Clustering Engine (Pure + Isolate-Safe)

### 2.1 — الفكرة

- بناخد كل النقاط (lat/lng) الظاهرة حالياً في الشاشة (`visibleRegion`) + مستوى الـ zoom.
- نحوّل كل نقطة لإحداثيات "world pixel" عبر Web-Mercator projection (نفس اللي بتستخدمه خرائط الـ tile-based زي Google Maps نفسها).
- نقسّم المساحة لـ grid cells (كل خلية = `clusterRadiusPx` بيكسل، افتراضياً 70px).
- أي نقطتين تقعوا في نفس الخلية → بيتجمعوا في cluster واحد (بمركز = متوسط الإحداثيات).
- الناتج: قائمة `MapClusterGroup` — كل واحدة إما نقطة واحدة (`isSingle == true`) أو تجميعة.

### 2.2 — لماذا لازم تكون الدالة "Pure" و"Isolate-Safe"؟

`compute()` في Flutter بيشغّل الدالة في **isolate منفصل تماماً** — مفيش shared memory، مفيش Flutter engine، مفيش plugin registration. يعني:

- ❌ **ممنوع** تمرر `LatLng` / `LatLngBounds` (كائنات من `google_maps_flutter`) — لأن تمريرها ممكن يجر تسجيل الـ plugin للـ isolate الخلفي بلا داعي، وده بطيء وغير ضروري.
- ✅ **لازم** تحوّل كل حاجة لـ primitives (أرقام، `Int32List`, `Float64List`, `String`) قبل ما تدخل الـ isolate.
- ❌ **ممنوع** أي closures أو دوال بتاخد context خارجي — الدالة لازم تكون top-level أو static.
- ✅ الـ request/response objects لازم تكون immutable وتتكوّن من primitive types بس.

### 2.3 — الكود الكامل (`map_clustering.dart`)

```dart
import 'dart:math' as math;
import 'dart:typed_data';

/// مجموعة واحدة بعد الـ clustering — إما نقطة وحيدة (isSingle, count == 1)
/// أو عدة عناصر قريبة من بعضها على الشاشة عند الـ zoom الحالي فاندمجوا
/// في فقاعة (bubble) واحدة.
class MapClusterGroup {
  const MapClusterGroup({
    required this.itemIds,
    required this.lat,
    required this.lng,
    required this.boundsSouthwestLat,
    required this.boundsSouthwestLng,
    required this.boundsNortheastLat,
    required this.boundsNortheastLng,
  });

  /// الـ IDs الأصلية للعناصر داخل هذه المجموعة.
  final List<int> itemIds;

  /// مركز المجموعة (centroid) — هنا بالظبط بيتحط الـ marker (نقطة مفردة
  /// أو فقاعة الـ cluster).
  final double lat;
  final double lng;

  /// الصندوق المحيط بكل عناصر المجموعة — يُستخدم لزوم الكاميرا بالقدر
  /// الكافي عشان تفكّك الـ cluster عند الضغط عليه.
  final double boundsSouthwestLat;
  final double boundsSouthwestLng;
  final double boundsNortheastLat;
  final double boundsNortheastLng;

  int get count => itemIds.length;
  bool get isSingle => itemIds.length == 1;
}

/// كل ما تحتاجه [clusterItems] — بصيغة primitive typed lists فقط،
/// عشان الطلب بالكامل ينجو من الـ copy اللي بيعمله `compute()` عبر حدود
/// الـ isolate. تمرير `LatLng`/`LatLngBounds` هيجر تسجيل الـ plugin
/// الخاص بـ google_maps_flutter للـ isolate الخلفي بلا أي داعٍ.
class MapClusterRequest {
  const MapClusterRequest({
    required this.itemIds,
    required this.lats,
    required this.lngs,
    required this.zoom,
    required this.visibleSouthwestLat,
    required this.visibleSouthwestLng,
    required this.visibleNortheastLat,
    required this.visibleNortheastLng,
    this.clusterRadiusPx = 70,
    this.viewportPadding = 0.25,
  });

  final Int32List itemIds;
  final Float64List lats;
  final Float64List lngs;

  final double zoom;

  final double visibleSouthwestLat;
  final double visibleSouthwestLng;
  final double visibleNortheastLat;
  final double visibleNortheastLng;

  /// حجم خلية الـ grid بالبيكسل عند [zoom] — عنصرين يقعوا في نفس
  /// الـ cluster لو المسافة بينهم على الشاشة أقل من ده. الافتراضي 70px
  /// يطابق عرض الـ pin المدمج (compact)، عشان مبيصلحش يتراكب pin كامل
  /// فوق التاني.
  final double clusterRadiusPx;

  /// هامش إضافي حوالين المنطقة الظاهرة (كنسبة من عرضها/ارتفاعها) عشان
  /// pin على حافة الشاشة ميختفيش/يظهر فجأة أثناء الـ pan.
  final double viewportPadding;
}

/// دالة Pure، top-level، وآمنة للـ isolate: مفيش Flutter binding، مفيش
/// plugin registration، مفيش closures — كل حاجة بتلمسها هي primitive
/// اتبعتلها مباشرة، فـ `compute()` يقدر يشغّلها على background isolate
/// من غير ما يجر أي engine state معاه.
///
/// **قاعدة الأداء:** تحت عتبة معينة من العناصر (شوف `_isolateThreshold`
/// في الـ ViewController) نادِ الدالة دي مباشرة بدل `compute()` — فتح
/// isolate بيكلّف أكتر من حساب الـ grid math نفسه للعدد الصغير.
List<MapClusterGroup> clusterItems(MapClusterRequest request) {
  final count = request.itemIds.length;
  if (count == 0) return const [];

  final latSpan = (request.visibleNortheastLat - request.visibleSouthwestLat)
      .abs();
  var lngSpan = request.visibleNortheastLng - request.visibleSouthwestLng;
  final crossesAntimeridian = lngSpan < 0;
  if (crossesAntimeridian) lngSpan += 360;

  final latPad = latSpan * request.viewportPadding;
  final lngPad = lngSpan * request.viewportPadding;

  final minLat = request.visibleSouthwestLat - latPad;
  final maxLat = request.visibleNortheastLat + latPad;
  final minLng = request.visibleSouthwestLng - lngPad;
  final maxLng = request.visibleNortheastLng + lngPad;

  bool inView(double lat, double lng) {
    if (lat < minLat || lat > maxLat) return false;
    if (!crossesAntimeridian) return lng >= minLng && lng <= maxLng;
    return lng >= minLng || lng <= maxLng;
  }

  final worldScale = 256.0 * math.pow(2, request.zoom);
  final buckets = <String, List<int>>{};

  for (var i = 0; i < count; i++) {
    final lat = request.lats[i];
    final lng = request.lngs[i];
    if (!inView(lat, lng)) continue;

    final world = _projectToWorld(lat, lng);
    final px = world.x * worldScale;
    final py = world.y * worldScale;
    final gx = (px / request.clusterRadiusPx).floor();
    final gy = (py / request.clusterRadiusPx).floor();

    (buckets['$gx:$gy'] ??= <int>[]).add(i);
  }

  final groups = <MapClusterGroup>[];
  for (final indices in buckets.values) {
    var sumLat = 0.0;
    var sumLng = 0.0;
    var swLat = double.infinity;
    var swLng = double.infinity;
    var neLat = -double.infinity;
    var neLng = -double.infinity;
    final ids = <int>[];

    for (final i in indices) {
      final lat = request.lats[i];
      final lng = request.lngs[i];
      ids.add(request.itemIds[i]);
      sumLat += lat;
      sumLng += lng;
      if (lat < swLat) swLat = lat;
      if (lat > neLat) neLat = lat;
      if (lng < swLng) swLng = lng;
      if (lng > neLng) neLng = lng;
    }

    groups.add(
      MapClusterGroup(
        itemIds: ids,
        lat: sumLat / ids.length,
        lng: sumLng / ids.length,
        boundsSouthwestLat: swLat,
        boundsSouthwestLng: swLng,
        boundsNortheastLat: neLat,
        boundsNortheastLng: neLng,
      ),
    );
  }

  return groups;
}

/// Web-Mercator projection لإحداثيات "world" منظّمة بين [0,1] — مستقلة
/// عن الـ zoom، نفس المعادلة اللي بتستخدمها الـ tile-based map SDKs
/// (ومكتبات clustering زي `supercluster`) قبل ما تعمل scale بـ حجم
/// العالم عند الـ zoom.
({double x, double y}) _projectToWorld(double lat, double lng) {
  final sinLat = math.sin(lat * math.pi / 180.0);
  final x = (lng + 180.0) / 360.0;
  final y = 0.5 - math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi);
  return (x: x, y: y);
}
```

> **هذا الملف قابل للنسخ حرفياً 1:1 لأي مشروع** — مفيش أي اعتماد على design tokens أو business logic. غيّر بس اسم الحقل `itemIds` لو حابب.

---

## 3. الطبقة 2 — Pin Spec + Painter (رسم الـ Markers كـ Bitmaps)

### 3.1 — الفكرة

`GoogleMap` (native marker) بياخد `BitmapDescriptor` — يعني صورة جاهزة (PNG bytes)، مش widget tree. الحل: نرسم كل شكل pin بـ `dart:ui` (`Canvas` + `PictureRecorder`) ونحوّله لـ bytes، بدل ما نبني widget ونـ screenshot له (أبطأ بكتير).

### 3.2 — أنواع الـ Pins (Sealed Class Pattern)

عندنا 3 أنواع أساسية تغطي 95% من حالات الاستخدام:

1. **`CompactPinSpec`** — الافتراضي لأي عنصر غير محدد: نص واحد بس (سعر، اسم منطقة، تصنيف...) جوه pill صغير. أرخص حاجة نرسمها لأنها بدون صورة.
2. **`ExpandedPinSpec`** — للعنصر المحدد (selected) بس: كارت أكبر فيه صورة + عنوان + pill سعر/تصنيف.
3. **`ClusterPinSpec`** — فقاعة دائرية فيها رقم يمثل عدد العناصر المجمّعة.

كل spec عنده `cacheKey` — لو اتنين عناصر رجّعوا نفس الـ `cacheKey`، الـ cache (الطبقة الجاية) هترسم بيتماب واحد بس وتشاركه بينهم.

### 3.3 — الكود الكامل (`map_pin_spec.dart` + `card_pin_painter.dart`)

> **ملحوظة:** الكود الأصلي في مشروع `reserve-places` بيستخدم design tokens خاصة بالمشروع
> (`AppColors`, `AppSize`, `TextStyleEx`...). هنا الكود **معمم** ببارامترات صريحة
> (ألوان/مقاسات كـ parameters باختيارك) عشان تقدر تلزقه في أي مشروع فوراً، وبعدين
> تستبدل الأرقام الخام بـ design tokens مشروعك لو حابب.

```dart
// map_pin_spec.dart
sealed class MapPinSpec {
  const MapPinSpec();

  /// المفتاح اللي بيحدد لو اتنين specs لازم يشاركوا نفس البيتماب أو لا.
  String get cacheKey;
}

/// الـ pin الافتراضي لأي عنصر غير محدد: نص واحد بس جوه pill — بدون صورة،
/// عشان يفضل رخيص يترسم حتى لو عندك مئات العناصر على الخريطة.
class CompactPinSpec extends MapPinSpec {
  const CompactPinSpec({required this.label, this.isRtl = false});

  /// النص الظاهر (سعر، اسم منطقة، تقييم...الخ — حسب الدومين بتاعك).
  final String label;
  final bool isRtl;

  @override
  String get cacheKey => 'compact|$label|$isRtl';

  @override
  bool operator ==(Object other) =>
      other is CompactPinSpec && other.label == label && other.isRtl == isRtl;

  @override
  int get hashCode => Object.hash(label, isRtl);
}

/// الكارت الكامل (بالصورة) — يُستخدم فقط للعنصر المُحدد (selected) حالياً،
/// عشان تكلفة رسم صورة أعلى من نص بسيط.
class ExpandedPinSpec extends MapPinSpec {
  const ExpandedPinSpec({
    required this.title,
    required this.label,
    required this.imageUrl,
    this.isRtl = false,
  });

  final String title;
  final String label;
  final String imageUrl;
  final bool isRtl;

  @override
  String get cacheKey => 'expanded|$title|$label|$imageUrl|$isRtl';

  @override
  bool operator ==(Object other) =>
      other is ExpandedPinSpec &&
      other.title == title &&
      other.label == label &&
      other.imageUrl == imageUrl &&
      other.isRtl == isRtl;

  @override
  int get hashCode => Object.hash(title, label, imageUrl, isRtl);
}

/// فقاعة الـ cluster اللي بتمثّل [count] عنصر مجمّعين مع بعض عند الـ zoom
/// الحالي — شوف `clusterItems` في `map_clustering.dart`.
class ClusterPinSpec extends MapPinSpec {
  const ClusterPinSpec({required this.count});

  final int count;

  /// نحدّها بـ "99+" عشان cluster فيه 300 عنصر ميكبرش شكله (ولا الـ
  /// cache entry بتاعته) من غير حد.
  String get displayCount => count > 99 ? '99+' : '$count';

  @override
  String get cacheKey => 'cluster|$displayCount';

  @override
  bool operator ==(Object other) =>
      other is ClusterPinSpec && other.displayCount == displayCount;

  @override
  int get hashCode => displayCount.hashCode;
}
```

```dart
// card_pin_painter.dart
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'map_pin_spec.dart';

/// إعدادات الألوان/المقاسات القابلة للتخصيص — استبدلها بـ design tokens
/// مشروعك (AppColors/AppSize) لو حابب، أو سيبها كأرقام خام لو مشروع سريع.
abstract final class CardPinTheme {
  static const Color pillBackground = Colors.white;
  static const Color pillBorder = Color(0xFFE5E7EB);
  static const Color accent = Color(0xFF2563EB); // لون الدائرة/البوردر المميز
  static const Color textStrong = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color clusterFill = Color(0xFF2563EB);

  static const double compactPillWidth = 80;
  static const double compactPillHeight = 24;
  static const double compactDotSize = 18;
  static const double compactPillPaddingH = 8;
  static const double compactTextGap = 6;
  static const double compactPillRadius = 12; // = height/2 → كبسولة حقيقية

  static const double cardWidth = 68;
  static const double imageHeight = 46;
  static const double titleRowHeight = 19;
  static const double gap = 2;
  static const double pillWidth = 59;
  static const double pillHeight = 19;
  static const double dotSize = 14;
  static const double pillPaddingH = 6;
  static const double cardRadius = 12;
  static const double textGap = 4;

  static const TextStyle compactLabelStyle =
      TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: textStrong);
  static const TextStyle pillLabelStyle =
      TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: textStrong);
  static const TextStyle titleStyle =
      TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: textSecondary);
  static const TextStyle clusterTextStyle =
      TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white);
}

/// يرسم [MapPinSpec] لـ PNG bytes، بالإضافة إلى الـ geometry helpers
/// (`sizeFor`, `anchorFor`) اللي محتاجها الـ cache والـ ViewController
/// عشان يسلّموا الناتج لـ [Marker] الأصلي.
///
/// **عمداً مش شغّال على background isolate:** `PictureRecorder`، `Canvas`،
/// و`Picture.toImage` كلهم محتاجين الـ engine's raster context، اللي
/// موجود بس على الـ root isolate. الـ caching (مش نقل الرسم) هو اللي
/// بيخلي ده مش على الـ hot path.
abstract final class CardPinPainter {
  static double get _pillOffsetXInExpanded =>
      (CardPinTheme.cardWidth - CardPinTheme.pillWidth) / 2;

  static double get _expandedHeight =>
      CardPinTheme.imageHeight +
      CardPinTheme.titleRowHeight +
      CardPinTheme.gap +
      CardPinTheme.pillHeight;

  /// حجم الـ bitmap (بالـ logical pixels) اللي [spec] هيترسم فيه.
  static Size sizeFor(MapPinSpec spec) => switch (spec) {
        CompactPinSpec() =>
          const Size(CardPinTheme.compactPillWidth, CardPinTheme.compactPillHeight),
        ExpandedPinSpec() => Size(CardPinTheme.cardWidth, _expandedHeight),
        ClusterPinSpec() => Size.square(_clusterDiameter(spec)),
      };

  /// نقطة `[0,1]` منظّمة داخل البيتماب لازم تنزل بالظبط على `LatLng`
  /// بتاع العنصر — مركز الدائرة (dot) نفسها، مش مركز البيتماب الهندسي.
  static Offset anchorFor(MapPinSpec spec) => switch (spec) {
        CompactPinSpec(isRtl: final isRtl) => Offset(
            _dotCenterX(
                  pillOriginX: 0,
                  pillWidth: CardPinTheme.compactPillWidth,
                  dotSize: CardPinTheme.compactDotSize,
                  pillPaddingH: CardPinTheme.compactPillPaddingH,
                  isRtl: isRtl,
                ) /
                CardPinTheme.compactPillWidth,
            0.5,
          ),
        ExpandedPinSpec(isRtl: final isRtl) => Offset(
            _dotCenterX(
                  pillOriginX: _pillOffsetXInExpanded,
                  pillWidth: CardPinTheme.pillWidth,
                  dotSize: CardPinTheme.dotSize,
                  pillPaddingH: CardPinTheme.pillPaddingH,
                  isRtl: isRtl,
                ) /
                CardPinTheme.cardWidth,
            (CardPinTheme.imageHeight +
                    CardPinTheme.titleRowHeight +
                    CardPinTheme.gap +
                    CardPinTheme.pillHeight / 2) /
                _expandedHeight,
          ),
        ClusterPinSpec() => const Offset(0.5, 0.5),
      };

  static double _dotCenterX({
    required double pillOriginX,
    required double pillWidth,
    required double dotSize,
    required double pillPaddingH,
    required bool isRtl,
  }) {
    final withinPill = isRtl
        ? pillWidth - pillPaddingH - dotSize / 2
        : pillPaddingH + dotSize / 2;
    return pillOriginX + withinPill;
  }

  static double _clusterDiameter(ClusterPinSpec spec) =>
      spec.displayCount.length > 2 ? 48.0 : 40.0;

  /// يرسم [spec] لـ PNG bytes عند [devicePixelRatio] — الـ caller
  /// (`MapMarkerIconCache`) بيسلّم الـ bytes دي مباشرة لـ
  /// `BitmapDescriptor.bytes`.
  static Future<Uint8List> paint(
    MapPinSpec spec, {
    required double devicePixelRatio,
  }) =>
      switch (spec) {
        CompactPinSpec() => _paintCompact(spec, devicePixelRatio),
        ExpandedPinSpec() => _paintExpanded(spec, devicePixelRatio),
        ClusterPinSpec() => _paintCluster(spec, devicePixelRatio),
      };

  static Future<Uint8List> _paintCompact(CompactPinSpec spec, double dpr) async {
    final size = sizeFor(spec);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, size.width * dpr, size.height * dpr),
    );
    canvas.scale(dpr);

    _paintPill(
      canvas,
      origin: Offset.zero,
      width: size.width,
      height: size.height,
      dotSize: CardPinTheme.compactDotSize,
      pillPaddingH: CardPinTheme.compactPillPaddingH,
      textGap: CardPinTheme.compactTextGap,
      radius: CardPinTheme.compactPillRadius,
      textStyle: CardPinTheme.compactLabelStyle,
      isRtl: spec.isRtl,
      labelText: spec.label,
      dotBorderColor: CardPinTheme.accent,
    );

    return _finish(recorder, size, dpr);
  }

  static Future<Uint8List> _paintExpanded(ExpandedPinSpec spec, double dpr) async {
    final size = sizeFor(spec);
    // بيتحمّل قبل ما نفتح الـ recorder عشان صورة بطيئة/عاطلة متعلّقش
    // الـ PictureRecorder — لو الصورة null بنعمل fallback لـ fill عادي.
    final image = await _loadNetworkImage(
      spec.imageUrl,
      targetWidth: (CardPinTheme.cardWidth * dpr).round(),
      targetHeight: (CardPinTheme.imageHeight * dpr).round(),
    );

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, size.width * dpr, size.height * dpr),
    );
    canvas.scale(dpr);

    final cardRect = Rect.fromLTWH(
      0,
      0,
      CardPinTheme.cardWidth,
      CardPinTheme.imageHeight + CardPinTheme.titleRowHeight,
    );
    final cardRRect =
        RRect.fromRectAndRadius(cardRect, Radius.circular(CardPinTheme.cardRadius));

    _drawRRectShadow(
      canvas,
      cardRRect,
      color: Colors.black.withValues(alpha: 0.1),
      blurRadius: 8,
      offset: const Offset(0, 4),
    );

    canvas.save();
    canvas.clipRRect(cardRRect);
    canvas.drawRRect(cardRRect, Paint()..color = Colors.white);

    final imageRect = Rect.fromLTWH(0, 0, CardPinTheme.cardWidth, CardPinTheme.imageHeight);
    if (image != null) {
      _drawImageCover(canvas, image, imageRect);
    } else {
      canvas.drawRect(imageRect, Paint()..color = CardPinTheme.pillBorder);
    }

    _paintText(
      canvas,
      text: spec.title,
      rect: Rect.fromLTWH(
        CardPinTheme.pillPaddingH,
        CardPinTheme.imageHeight,
        CardPinTheme.cardWidth - CardPinTheme.pillPaddingH * 2,
        CardPinTheme.titleRowHeight,
      ),
      style: CardPinTheme.titleStyle,
      isRtl: spec.isRtl,
      align: TextAlign.center,
    );
    canvas.restore();

    // بيترسم بعد الـ restore عشان يبان فوق الـ clip — زي ما الـ Border
    // بيترسم على حافة الـ box مش clipped جواه.
    canvas.drawRRect(
      cardRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = CardPinTheme.accent,
    );

    _paintPill(
      canvas,
      origin: Offset(
        _pillOffsetXInExpanded,
        CardPinTheme.imageHeight + CardPinTheme.titleRowHeight + CardPinTheme.gap,
      ),
      width: CardPinTheme.pillWidth,
      height: CardPinTheme.pillHeight,
      dotSize: CardPinTheme.dotSize,
      pillPaddingH: CardPinTheme.pillPaddingH,
      textGap: CardPinTheme.textGap,
      radius: CardPinTheme.cardRadius,
      textStyle: CardPinTheme.pillLabelStyle,
      isRtl: spec.isRtl,
      labelText: spec.label,
      dotBorderColor: CardPinTheme.accent,
    );

    return _finish(recorder, size, dpr);
  }

  static Future<Uint8List> _paintCluster(ClusterPinSpec spec, double dpr) async {
    final size = sizeFor(spec);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, size.width * dpr, size.height * dpr),
    );
    canvas.scale(dpr);

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    _drawCircleShadow(
      canvas,
      center: center,
      radius: radius,
      color: Colors.black.withValues(alpha: 0.15),
      blurRadius: 6,
      offset: const Offset(0, 2),
    );

    canvas.drawCircle(center, radius, Paint()..color = CardPinTheme.clusterFill);
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );

    _paintText(
      canvas,
      text: spec.displayCount,
      rect: Rect.fromLTWH(0, 0, size.width, size.height),
      style: CardPinTheme.clusterTextStyle,
      isRtl: false,
      align: TextAlign.center,
    );

    return _finish(recorder, size, dpr);
  }

  static Future<Uint8List> _finish(
    ui.PictureRecorder recorder,
    Size size,
    double dpr,
  ) async {
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * dpr).ceil(),
      (size.height * dpr).ceil(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    if (bytes == null) {
      throw StateError('CardPinPainter: failed to encode marker bitmap');
    }
    return bytes.buffer.asUint8List();
  }

  static void _paintPill(
    Canvas canvas, {
    required Offset origin,
    required double width,
    required double height,
    required double dotSize,
    required double pillPaddingH,
    required double textGap,
    required double radius,
    required TextStyle textStyle,
    required bool isRtl,
    required String labelText,
    required Color dotBorderColor,
  }) {
    final rect = Rect.fromLTWH(origin.dx, origin.dy, width, height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    _drawRRectShadow(
      canvas,
      rrect,
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 15,
    );

    canvas.drawRRect(rrect, Paint()..color = CardPinTheme.pillBackground);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = CardPinTheme.pillBorder,
    );

    final dotCenterX = _dotCenterX(
      pillOriginX: origin.dx,
      pillWidth: width,
      dotSize: dotSize,
      pillPaddingH: pillPaddingH,
      isRtl: isRtl,
    );
    final dotCenter = Offset(dotCenterX, origin.dy + height / 2);
    final dotRadius = dotSize / 2;

    _drawCircleShadow(
      canvas,
      center: dotCenter,
      radius: dotRadius,
      color: Colors.black.withValues(alpha: 0.1),
      blurRadius: 6,
    );
    canvas.drawCircle(dotCenter, dotRadius, Paint()..color = CardPinTheme.pillBorder);
    canvas.drawCircle(
      dotCenter,
      dotRadius - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = dotBorderColor,
    );

    // الدائرة هي العنصر "الفعلي-يمين" في الـ pill تحت RTL — يعني في
    // RTL النص دايماً بين الدائرة والحافة التانية، مش جنب نفس حافتها.
    final contentLeft = origin.dx + pillPaddingH;
    final contentRight = origin.dx + width - pillPaddingH;
    final textRect = isRtl
        ? Rect.fromLTRB(
            contentLeft,
            origin.dy,
            dotCenterX - dotRadius - textGap,
            origin.dy + height,
          )
        : Rect.fromLTRB(
            dotCenterX + dotRadius + textGap,
            origin.dy,
            contentRight,
            origin.dy + height,
          );

    _paintText(
      canvas,
      text: labelText,
      rect: textRect,
      style: textStyle,
      isRtl: isRtl,
      align: isRtl ? TextAlign.right : TextAlign.left,
    );
  }

  static void _paintText(
    Canvas canvas, {
    required String text,
    required Rect rect,
    required TextStyle style,
    required bool isRtl,
    required TextAlign align,
  }) {
    if (rect.width <= 0 || rect.height <= 0 || text.isEmpty) return;

    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: rect.width);

    final dx = switch (align) {
      TextAlign.right => rect.right - painter.width,
      TextAlign.left => rect.left,
      _ => rect.left + (rect.width - painter.width) / 2,
    };
    final dy = rect.top + (rect.height - painter.height) / 2;
    painter.paint(canvas, Offset(dx, dy));
  }

  static void _drawImageCover(Canvas canvas, ui.Image image, Rect dest) {
    final srcW = image.width.toDouble();
    final srcH = image.height.toDouble();
    if (srcW <= 0 || srcH <= 0) return;

    final scale = math.max(dest.width / srcW, dest.height / srcH);
    final coverDest = Rect.fromCenter(
      center: dest.center,
      width: srcW * scale,
      height: srcH * scale,
    );

    canvas.save();
    canvas.clipRect(dest);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, srcW, srcH),
      coverDest,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  static double _blurSigma(double blurRadius) =>
      blurRadius > 0 ? blurRadius * 0.57735 + 0.5 : 0;

  static void _drawRRectShadow(
    Canvas canvas,
    RRect rrect, {
    required Color color,
    required double blurRadius,
    Offset offset = Offset.zero,
  }) {
    final paint = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, _blurSigma(blurRadius));
    canvas.drawRRect(rrect.shift(offset), paint);
  }

  static void _drawCircleShadow(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double blurRadius,
    Offset offset = Offset.zero,
  }) {
    final paint = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, _blurSigma(blurRadius));
    canvas.drawCircle(center + offset, radius, paint);
  }

  /// يحمّل [url] كـ [ui.Image] مُفكّك، عبر نفس الـ cache بتاع
  /// `cached_network_image` — عشان صورة اتعرضت قبل كده في كارت عادي
  /// متتحملش من النت تاني.
  ///
  /// بترجع `null` — أبداً مترميش استثناء — على URL فاضي، فشل decode، أو
  /// خطأ شبكة: الـ caller بيعمل fallback لـ لون خام بدل ما يخسر الـ
  /// marker كله بسبب صورة واحدة عاطلة.
  static Future<ui.Image?> _loadNetworkImage(
    String url, {
    required int targetWidth,
    required int targetHeight,
  }) async {
    if (url.isEmpty || targetWidth <= 0 || targetHeight <= 0) return null;

    try {
      final provider = ResizeImage(
        CachedNetworkImageProvider(url),
        width: targetWidth,
        height: targetHeight,
      );
      final completer = Completer<ui.Image>();
      final stream = provider.resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          if (!completer.isCompleted) completer.complete(info.image);
          stream.removeListener(listener);
        },
        onError: (error, stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
          stream.removeListener(listener);
        },
      );
      stream.addListener(listener);
      return await completer.future;
    } catch (_) {
      return null;
    }
  }
}
```

> **تخصيص سريع:** لو عندك design tokens جاهزة (زي `AppColors`/`AppSize`) — استبدل `CardPinTheme` بيها مباشرة. الشكل العام للـ pin (pill + دائرة + نص) قابل لأي تعديل بصري بدون ما تلمس باقي الطبقات.

---

## 4. الطبقة 3 — Marker Icon Cache

### 4.1 — الفكرة

رسم بيتماب (حتى لو من `dart:ui` بدون widget tree) مش مجاني. `Marker` بتاع `google_maps_flutter` بيقارن الـ `icon` بالقيمة — يعني لو سلّمت نفس الـ `BitmapDescriptor` (نفس الـ instance) لعنصر مبيتغيرش، الـ native side بتتخطى الـ platform-channel round trip بالكامل.

### 4.2 — الكود الكامل (`map_marker_icon_cache.dart`)

```dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'card_pin_painter.dart';
import 'map_pin_spec.dart';

/// يرسم [MapPinSpec] إلى [BitmapDescriptor] مرة واحدة فقط لكل spec
/// مختلف، وبعدين يرجّع نفس الـ instance للأبد.
class MapMarkerIconCache {
  MapMarkerIconCache._();

  static final MapMarkerIconCache instance = MapMarkerIconCache._();

  final Map<String, BitmapDescriptor> _cache = {};
  final Map<String, Future<BitmapDescriptor>> _inFlight = {};

  /// يحوّل [spec] إلى [BitmapDescriptor]، برسمه مرة واحدة والاحتفاظ
  /// بالناتج. الطلبات المتزامنة لنفس الـ [spec] بتشارك رسمة واحدة
  /// "in-flight" بدل ما تتسابق مع بعضها — الخريطة بتعيد بناء كل الـ
  /// markers بتاعتها في `Future.wait` واحدة، فالـ de-duplication ده هو
  /// اللي بيمنع رسم نفس الـ pin مرتين.
  Future<BitmapDescriptor> resolve(
    MapPinSpec spec, {
    required double devicePixelRatio,
  }) {
    final key = '${spec.cacheKey}@$devicePixelRatio';

    final cached = _cache[key];
    if (cached != null) return SynchronousFuture(cached);

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = CardPinPainter.paint(spec, devicePixelRatio: devicePixelRatio)
        .then((bytes) {
      final icon = BitmapDescriptor.bytes(bytes, imagePixelRatio: devicePixelRatio);
      _cache[key] = icon;
      _inFlight.remove(key);
      return icon;
    });
    _inFlight[key] = future;
    return future;
  }

  /// يمسح كل البيتماب المخزّن — مفيد بعد تغيير اللغة (RTL/LTR) أو الثيم.
  void clear() {
    _cache.clear();
    _inFlight.clear();
  }
}
```

---

## 5. الطبقة 4 — GoogleMap Wrapper Widget

### 5.1 — الكود الكامل (`app_google_map_view.dart`)

```dart
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class AppMapMarkerPoint {
  const AppMapMarkerPoint({
    required this.id,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final double latitude;
  final double longitude;

  LatLng get position => LatLng(latitude, longitude);
}

/// غلاف بسيط حول `GoogleMap` — يدير فقط الـ camera الابتدائية. أي
/// تحديث لاحق للـ markers بيمرّ عبر `markers` (يفضّل من `ValueNotifier`
/// في الطبقة الأعلى) بدل ما الويدجت ده يُعاد بناؤه بالكامل.
class AppGoogleMapView extends StatefulWidget {
  const AppGoogleMapView({
    super.key,
    required this.latitude,
    required this.longitude,
    this.markerPoints = const [],
    this.markers = const {},
    this.zoom = 13,
    this.onMapCreated,
    this.onCameraIdle,
    this.onCameraMove,
    this.onTap,
  });

  final double latitude;
  final double longitude;
  final List<AppMapMarkerPoint> markerPoints;

  /// Native map markers — كلها بترندر من الـ platform SDK، بدون أي
  /// Flutter widget tree. مرّر `Set` من `ValueNotifier` في الـ caller
  /// عشان تحديثه ميعملش rebuild للويدجت ده نفسه.
  final Set<Marker> markers;
  final double zoom;
  final ValueChanged<GoogleMapController>? onMapCreated;
  final VoidCallback? onCameraIdle;
  final VoidCallback? onCameraMove;

  /// الضغط على خلفية الخريطة الفاضية — بخلاف الضغط على marker — مثلاً
  /// لمسح الـ selection الحالي.
  final ValueChanged<LatLng>? onTap;

  @override
  State<AppGoogleMapView> createState() => _AppGoogleMapViewState();
}

class _AppGoogleMapViewState extends State<AppGoogleMapView> {
  LatLng get _fallbackTarget {
    final hasCoordinates = widget.latitude != 0 || widget.longitude != 0;
    return LatLng(
      hasCoordinates ? widget.latitude : 24.7136, // الرياض كـ fallback — غيّرها لمنطقتك
      hasCoordinates ? widget.longitude : 46.6753,
    );
  }

  List<AppMapMarkerPoint> get _effectivePoints {
    if (widget.markerPoints.isNotEmpty) return widget.markerPoints;
    return [
      AppMapMarkerPoint(
        id: 'center',
        latitude: _fallbackTarget.latitude,
        longitude: _fallbackTarget.longitude,
      ),
    ];
  }

  LatLng get _cameraTarget {
    final points = _effectivePoints;
    if (points.length == 1) return points.first.position;

    var latSum = 0.0;
    var lngSum = 0.0;
    for (final point in points) {
      latSum += point.latitude;
      lngSum += point.longitude;
    }
    return LatLng(latSum / points.length, lngSum / points.length);
  }

  double get _cameraZoom => _effectivePoints.length > 1 ? widget.zoom - 1.5 : widget.zoom;

  // مفيش `dispose()` override هنا عمداً: الـ `State` بتاع `GoogleMap`
  // نفسه بيستنى الـ controller بتاعه ويعمله dispose جوه الـ dispose
  // بتاعه هو. عمل `controller.dispose()` تاني من هنا كان بيضيف وزن
  // إضافي مش بيضيف أي أمان.

  @override
  Widget build(BuildContext context) => GoogleMap(
        initialCameraPosition: CameraPosition(target: _cameraTarget, zoom: _cameraZoom),
        markers: widget.markers,
        onMapCreated: widget.onMapCreated,
        onCameraIdle: widget.onCameraIdle,
        onCameraMove: (_) => widget.onCameraMove?.call(),
        onTap: widget.onTap,
        myLocationButtonEnabled: false,
        myLocationEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
        compassEnabled: false,
      );
}
```

### 5.2 — نسخة أبسط بدون clustering (لعرض نقطة/عدة نقاط ثابتة فقط)

لو محتاج بس تعرض موقع واحد أو عدة مواقع ثابتة (مثلاً "preview" لعنوان) **بدون** clustering أو تفاعل — استخدم widget أخف زي ده بدل الطبقات الأربعة اللي فاتت بالكامل:

```dart
class AppGoogleMapPreview extends StatelessWidget {
  const AppGoogleMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height,
    this.width,
    this.zoom = 13,
    this.markerId = 'location',
    this.markerPoints = const [],
    this.borderRadius,
  });

  final double latitude;
  final double longitude;
  final double? height;
  final double? width;
  final double zoom;
  final String markerId;
  final List<AppMapMarkerPoint> markerPoints;
  final BorderRadius? borderRadius;

  List<AppMapMarkerPoint> get _effectivePoints => markerPoints.isNotEmpty
      ? markerPoints
      : [AppMapMarkerPoint(id: markerId, latitude: latitude, longitude: longitude)];

  LatLng get _cameraTarget {
    final points = _effectivePoints;
    if (points.length == 1) return points.first.position;
    var latSum = 0.0, lngSum = 0.0;
    for (final p in points) {
      latSum += p.latitude;
      lngSum += p.longitude;
    }
    return LatLng(latSum / points.length, lngSum / points.length);
  }

  double get _cameraZoom => _effectivePoints.length > 1 ? zoom - 1.5 : zoom;

  Set<Marker> get _markers => {
        for (final p in _effectivePoints) Marker(markerId: MarkerId(p.id), position: p.position),
      };

  @override
  Widget build(BuildContext context) {
    final map = GoogleMap(
      initialCameraPosition: CameraPosition(target: _cameraTarget, zoom: _cameraZoom),
      markers: _markers,
      liteModeEnabled: true, // static snapshot بدل خريطة تفاعلية كاملة — أخف بكتير
      myLocationButtonEnabled: false,
      myLocationEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      scrollGesturesEnabled: false,
      zoomGesturesEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      compassEnabled: false,
    );

    final sizedMap = SizedBox(height: height, width: width ?? double.infinity, child: map);
    if (borderRadius == null) return sizedMap;
    return ClipRRect(borderRadius: borderRadius!, child: sizedMap);
  }
}
```

> **متى تستخدم أي widget؟**
> - **`AppGoogleMapPreview`** → كارت صغير لعرض موقع فقط (تفاصيل الحجز، صفحة العنوان). `liteModeEnabled: true` بيخليها "صورة" مش خريطة تفاعلية — أخف استهلاك بكتير.
> - **`AppGoogleMapView` + الطبقات 1-3-5** → شاشة خريطة كاملة تفاعلية فيها عشرات/مئات الكاردات.

---

## 6. الطبقة 5 — MapViewController (المايسترو)

### 6.1 — الفكرة العامة

هنا بيحصل كل الـ orchestration:

1. **فلترة العناصر** اللي عندها إحداثيات صالحة (`lat != 0 || lng != 0`).
2. **ضبط الكاميرا تلقائياً** أول مرة (`fitCameraToUnits`) بحيث كل العناصر تبان في الشاشة.
3. **إعادة بناء الـ markers فقط عند `onCameraIdle`** — مش عند كل `onCameraMove` (ده أهم قرار أداء في الملف كله؛ إعادة البناء كل فريم أثناء الـ pan = platform-channel traffic رهيب).
4. **قراءة الـ viewport + الـ zoom الحاليين** (استدعائين للـ platform channel، مش استدعاء لكل عنصر).
5. **تشغيل الـ clustering** — inline لو العدد صغير، أو عبر `compute()` لو العدد كبير.
6. **رسم/كاش الأيقونات** لكل مجموعة (عنصر مفرد أو cluster).
7. **إدارة الـ selection** (تحديد عنصر) بإعادة بناء الـ markers المتأثرة فقط، مش كل الخريطة.
8. **تكبير الكاميرا على الـ cluster** عند الضغط عليه.

### 6.2 — الكود الكامل (معمّم بـ Generics — `map_cards_view_controller.dart`)

> **كيف تخصصه لمشروعك:** الكلاس ده `Generic<T>` — مرره أي entity عندك (فندق/عقار/مطعم...) طالما قدرت تدّيله:
> - دالة تستخرج `id` (لازم يكون `int`، أو استخدم index لو الـ id string).
> - دالة تستخرج `lat`/`lng`.
> - دالة تبني `MapPinSpec` من العنصر (للحالة العادية والحالة المحددة).
> - callback لما يتحدد عنصر (تفتح كارت تفاصيله تحت الخريطة، مثلاً).

```dart
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'map_clustering.dart';
import 'marker_icons/card_pin_painter.dart';
import 'marker_icons/map_marker_icon_cache.dart';
import 'marker_icons/map_pin_spec.dart';

/// المايسترو العام لأي شاشة "كاردات على خريطة" — Generic على [T]
/// (نوع الـ entity/الكارت بتاعك).
class MapCardsViewController<T> {
  MapCardsViewController({
    required this.idOf,
    required this.latOf,
    required this.lngOf,
    required this.compactSpecOf,
    required this.expandedSpecOf,
    this.isRtl = false,
    this.isolateThreshold = 80,
  });

  /// يستخرج id فريد (int) من العنصر — يُستخدم كـ marker key وكمفتاح
  /// clustering.
  final int Function(T item) idOf;
  final double Function(T item) latOf;
  final double Function(T item) lngOf;

  /// وصفة الرسم للعنصر العادي (غير محدد).
  final MapPinSpec Function(T item) compactSpecOf;

  /// وصفة الرسم للعنصر المحدد (selected) — عادة كارت أكبر بصورة.
  final MapPinSpec Function(T item) expandedSpecOf;

  final bool isRtl;

  final ValueNotifier<int?> selectedItemId = ValueNotifier(null);
  final ValueNotifier<Set<Marker>> markers = ValueNotifier(const {});

  GoogleMapController? _mapController;
  List<T> _mappable = const [];
  Map<int, T> _itemsById = const {};
  List<MapClusterGroup> _lastGroups = const [];

  int _rebuildGeneration = 0;
  bool _cameraFitted = false;

  /// رسم بيتماب وشحنه للـ platform channel مش مجاني — تحت العدد ده،
  /// تكلفة فتح الـ isolate نفسه (~1-3ms) أعلى من أي حاجة هيوفّرها grid
  /// math. عدّل الرقم حسب قياسك الفعلي (profiling) على أجهزة ضعيفة.
  final int isolateThreshold;

  double _devicePixelRatio = 1;

  List<T> mappableItems(List<T> items) =>
      items.where((e) => latOf(e) != 0 || lngOf(e) != 0).toList(growable: false);

  void attachMapController(GoogleMapController controller, {required double devicePixelRatio}) {
    _mapController = controller;
    _devicePixelRatio = devicePixelRatio <= 0 ? 1 : devicePixelRatio;
  }

  void onMapReady() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fitCameraIfNeeded();
      unawaited(_rebuildMarkers());
    });
  }

  void setItems(List<T> items) {
    _mappable = mappableItems(items);
    _itemsById = {for (final e in _mappable) idOf(e): e};
    selectedItemId.value = null;
    _fitCameraIfNeeded();
    unawaited(_rebuildMarkers());
  }

  /// الـ idle هي أيضاً أول لحظة نضمن فيها إن الخريطة اتقاست فعلاً — ولذا
  /// هي المكان الوحيد اللي بيتقرا فيه viewport/zoom جديد ويترسم الـ
  /// markers. عمداً مفيش `onCameraMove` hook هنا: إعادة البناء كل فريم
  /// هو بالظبط الـ platform-channel traffic اللي التصميم ده بيتجنبه.
  void onCameraIdle() {
    _fitCameraIfNeeded();
    unawaited(_rebuildMarkers());
  }

  void selectItem(int itemId) {
    final previous = selectedItemId.value;
    if (previous == itemId) return;
    selectedItemId.value = itemId;
    unawaited(_refreshSelectionMarkers({?previous, itemId}));
  }

  void clearSelection() {
    final previous = selectedItemId.value;
    if (previous == null) return;
    selectedItemId.value = null;
    unawaited(_refreshSelectionMarkers({previous}));
  }

  T? findItem(int itemId) => _itemsById[itemId];

  void _fitCameraIfNeeded() {
    if (_cameraFitted || _mapController == null) return;
    if (_mappable.isEmpty) return;

    _cameraFitted = true;
    unawaited(fitCameraToItems(_mappable));
  }

  Future<void> fitCameraToItems(List<T> mappable) async {
    final controller = _mapController;
    if (controller == null || mappable.isEmpty) return;

    try {
      if (mappable.length == 1) {
        final item = mappable.first;
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(latOf(item), lngOf(item)), 13),
        );
        return;
      }

      var minLat = latOf(mappable.first);
      var maxLat = minLat;
      var minLng = lngOf(mappable.first);
      var maxLng = minLng;

      for (final item in mappable) {
        final lat = latOf(item);
        final lng = lngOf(item);
        if (lat < minLat) minLat = lat;
        if (lat > maxLat) maxLat = lat;
        if (lng < minLng) minLng = lng;
        if (lng > maxLng) maxLng = lng;
      }

      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(southwest: LatLng(minLat, minLng), northeast: LatLng(maxLat, maxLng)),
          80, // padding بالبيكسل — استبدلها بـ AppSize.sW80 لو عندك design tokens
        ),
      );
    } catch (_) {
      // على Android بترمي "Map size can't be 0" لحد ما الـ map view
      // تتقاس فعلياً، وده بيحصل بعد فريم واحد من الإنشاء. لو ابتلعناها
      // بصمت من غير نرجّع الفلاج، الكاميرا هتفضل عالقة في مكانها
      // الابتدائي والـ pins هتترسم في مكان تاني تماماً على الشاشة — لذا
      // نرجّع الفلاج ونسيب الـ onCameraIdle الجاية تحاول تاني.
      _cameraFitted = false;
    }
  }

  /// المكان الوحيد اللي بيتعاد فيه بناء الـ marker set من الصفر: بيقرا
  /// الـ viewport + الـ zoom الحاليين (استدعائين للـ platform channel،
  /// مش استدعاء لكل عنصر)، يعمل clustering في Dart، وبعدين يرسم/يكاش
  /// أي بيتماب محتاجه الـ clustering ده فعلياً.
  Future<void> _rebuildMarkers() async {
    final token = ++_rebuildGeneration;
    final controller = _mapController;
    if (controller == null) return;

    final mappable = _mappable;
    if (mappable.isEmpty) {
      _lastGroups = const [];
      if (token == _rebuildGeneration) markers.value = const {};
      return;
    }

    LatLngBounds visibleRegion;
    double zoom;
    try {
      visibleRegion = await controller.getVisibleRegion();
      zoom = await controller.getZoomLevel();
    } catch (_) {
      // نفس "الخريطة لسه متقاساتش" اللي fitCameraToItems متسامح معاها.
      return;
    }
    if (token != _rebuildGeneration) return;

    final request = MapClusterRequest(
      itemIds: Int32List.fromList([for (final e in mappable) idOf(e)]),
      lats: Float64List.fromList([for (final e in mappable) latOf(e)]),
      lngs: Float64List.fromList([for (final e in mappable) lngOf(e)]),
      zoom: zoom,
      visibleSouthwestLat: visibleRegion.southwest.latitude,
      visibleSouthwestLng: visibleRegion.southwest.longitude,
      visibleNortheastLat: visibleRegion.northeast.latitude,
      visibleNortheastLng: visibleRegion.northeast.longitude,
    );

    final groups = mappable.length >= isolateThreshold
        ? await compute(clusterItems, request)
        : clusterItems(request);
    if (token != _rebuildGeneration) return;

    _lastGroups = groups;

    final built = await Future.wait([
      for (final group in groups)
        if (group.isSingle)
          _buildSingleMarker(_itemsById[group.itemIds.first] as T, group)
        else
          _buildClusterMarker(group),
    ]);
    if (token != _rebuildGeneration) return;

    markers.value = built.toSet();
  }

  /// يعيد بناء الـ markers الخاصة بـ [itemIds] فقط — العنصر المُحدد
  /// سابقاً والمُحدد حديثاً — باستخدام نتيجة الـ clustering المخزّنة من
  /// آخر عملية rebuild كاملة. تغيير الـ selection مبيحركش الكاميرا، فمفيش
  /// داعي نعيد قراءة الـ viewport أو نعيد الـ clustering للعناصر التانية.
  Future<void> _refreshSelectionMarkers(Set<int> itemIds) async {
    final token = _rebuildGeneration;
    final updates = <Marker>[];

    for (final itemId in itemIds) {
      final group = _singleGroupFor(itemId);
      final item = _itemsById[itemId];
      if (group == null || item == null) continue;
      updates.add(await _buildSingleMarker(item, group));
    }
    if (updates.isEmpty || token != _rebuildGeneration) return;

    final merged = <MarkerId, Marker>{for (final m in markers.value) m.markerId: m};
    for (final m in updates) {
      merged[m.markerId] = m;
    }
    markers.value = merged.values.toSet();
  }

  MapClusterGroup? _singleGroupFor(int itemId) {
    for (final group in _lastGroups) {
      if (group.isSingle && group.itemIds.first == itemId) return group;
    }
    return null;
  }

  Future<Marker> _buildSingleMarker(T item, MapClusterGroup group) async {
    final itemId = idOf(item);
    final isSelected = selectedItemId.value == itemId;
    final spec = isSelected ? expandedSpecOf(item) : compactSpecOf(item);

    final icon = await MapMarkerIconCache.instance.resolve(
      spec,
      devicePixelRatio: _devicePixelRatio,
    );

    return Marker(
      markerId: MarkerId('item-$itemId'),
      position: LatLng(latOf(item), lngOf(item)),
      icon: icon,
      anchor: CardPinPainter.anchorFor(spec),
      zIndexInt: isSelected ? 2 : 0,
      consumeTapEvents: true,
      onTap: () => selectItem(itemId),
    );
  }

  Future<Marker> _buildClusterMarker(MapClusterGroup group) async {
    final spec = ClusterPinSpec(count: group.count);
    final icon = await MapMarkerIconCache.instance.resolve(
      spec,
      devicePixelRatio: _devicePixelRatio,
    );

    return Marker(
      markerId: MarkerId('cluster-${group.itemIds.join('-')}'),
      position: LatLng(group.lat, group.lng),
      icon: icon,
      anchor: CardPinPainter.anchorFor(spec),
      zIndexInt: 1,
      consumeTapEvents: true,
      onTap: () => unawaited(_zoomToCluster(group)),
    );
  }

  Future<void> _zoomToCluster(MapClusterGroup group) async {
    final controller = _mapController;
    if (controller == null) return;

    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(group.boundsSouthwestLat, group.boundsSouthwestLng),
            northeast: LatLng(group.boundsNortheastLat, group.boundsNortheastLng),
          ),
          60,
        ),
      );
    } catch (_) {
      // نفس الـ race اللي fitCameraToItems متسامح معاه.
    }
  }

  void dispose() {
    selectedItemId.dispose();
    markers.dispose();
  }
}
```

> **ملحوظة مهمة عن `zIndexInt`:** ده اسم الخاصية في نسخ حديثة من `google_maps_flutter` (>= 2.5 تقريباً). لو نسختك أقدم، استخدم `zIndex` (دايماً `double`) بدل `zIndexInt`. تأكد من التوافق مع نسخة الـ package في `pubspec.yaml`.

---

## 7. الطبقة 6 — Screen/Body Wiring

### 7.1 — مثال تجميعي (Generic — استبدل `HotelEntity` و`UnitsListCubit` بمشروعك)

```dart
class MapCardsSection<T> extends StatelessWidget {
  const MapCardsSection({
    super.key,
    required this.controller,
    required this.items,
    required this.selectedCardBuilder,
  });

  final MapCardsViewController<T> controller;

  /// القائمة الحالية من الـ Bloc/Cubit/Provider بتاعك — مرّرها من الـ
  /// caller عبر BlocListener/Selector عشان الويدجت ده نفسه يفضل بسيط.
  final List<T> items;

  /// بيبني الكارت اللي بيظهر تحت الخريطة لما عنصر يتحدد.
  final Widget Function(BuildContext context, T item) selectedCardBuilder;

  @override
  Widget build(BuildContext context) {
    // مهم: استدعِ setItems فقط لما القايمة تتغيّر فعلياً (استخدم
    // listenWhen/Selector من نظام الـ state بتاعك) — مش على كل rebuild.
    return Stack(
      fit: StackFit.expand,
      children: [
        ValueListenableBuilder<Set<Marker>>(
          valueListenable: controller.markers,
          builder: (_, markers, __) => AppGoogleMapView(
            latitude: 24.7136,
            longitude: 46.6753,
            markers: markers,
            onMapCreated: (mapController) {
              controller.attachMapController(
                mapController,
                devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
              );
              controller.onMapReady();
            },
            onCameraIdle: controller.onCameraIdle,
            onTap: (_) => controller.clearSelection(),
          ),
        ),
        ValueListenableBuilder<int?>(
          valueListenable: controller.selectedItemId,
          builder: (_, selectedId, __) {
            if (selectedId == null) return const SizedBox.shrink();
            final item = controller.findItem(selectedId);
            if (item == null) return const SizedBox.shrink();

            return Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: selectedCardBuilder(context, item),
            );
          },
        ),
      ],
    );
  }
}
```

### 7.2 — الربط الفعلي مع الـ state management (مثال Bloc/Cubit)

```dart
class _HotelsMapMapSection extends StatelessWidget {
  const _HotelsMapMapSection({required this.mapController});
  final MapCardsViewController<HotelEntity> mapController;

  @override
  Widget build(BuildContext context) {
    return BlocListener<HotelsListCubit, PaginatedState<HotelEntity>>(
      // مهم جداً: listenWhen يمنع setItems من إعادة الرسم على أي state
      // change تاني (مثلاً favorite toggle) مش بيلمس القايمة نفسها.
      listenWhen: (previous, current) => previous.data.items != current.data.items,
      listener: (_, state) => mapController.setItems(state.data.items),
      child: MapCardsSection<HotelEntity>(
        controller: mapController,
        items: context.watch<HotelsListCubit>().state.data.items,
        selectedCardBuilder: (context, hotel) => HotelCardWidget(hotel: hotel),
      ),
    );
  }
}
```

### 7.3 — الربط مع state management تاني (لو مش Bloc)

| نظام الإدارة | مكافئ `BlocListener(listenWhen: ...)` |
|---|---|
| **Riverpod** | `ref.listen<List<T>>(itemsProvider, (prev, next) { if (prev != next) controller.setItems(next); })` |
| **Provider** | `context.select<MyModel, List<T>>((m) => m.items)` + `addPostFrameCallback` عند التغيير، أو `Consumer` + مقارنة يدوية |
| **GetX** | `ever(controller.items, (items) => mapController.setItems(items))` |
| **setState خام** | نادِ `mapController.setItems(items)` مباشرة داخل `didUpdateWidget` لو الـ items اتغيرت |

**القاعدة المشتركة بغض النظر عن نظام الإدارة:** استدعِ `setItems()` **فقط عند تغيّر القائمة فعلياً** (مقارنة مرجعية أو identity)، **مش** على كل rebuild — وإلا هتعيد بناء كل الـ markers وتضيع أي optimizations.

---

## 8. لماذا الـ Isolate؟ — شرح تفصيلي للقرار الهندسي

### 8.1 — المشكلة بدون isolate

لو عندك 300 فندق على الخريطة، وكل مرة الكاميرا تتحرك:
1. لازم تحسب لكل نقطة الإحداثيات على الشاشة (Mercator projection).
2. تجمّعها في grid cells.
3. تحسب centroid لكل مجموعة.

الحسبة دي (300 عنصر × عمليات رياضية) ممكن تاخد كام مللي ثانية على معالج ضعيف — وهي بتحصل على **الـ main isolate** يعني **نفس thread الـ UI**. لو استغرقت أكتر من ~16ms (budget الفريم الواحد على 60fps) هتحس بـ **jank** (تقطيع) في أي حركة تانية بتحصل في نفس اللحظة.

### 8.2 — الحل: `compute()`

```dart
final groups = mappable.length >= isolateThreshold
    ? await compute(clusterItems, request)
    : clusterItems(request);
```

`compute()` بتعمل:
1. تفتح isolate جديد (أو تستخدم واحد من pool داخلي حسب نسخة Flutter).
2. تنسخ الـ `request` (لازم يكون عبارة عن primitives — عشان كده كل الـ typed lists في `MapClusterRequest`).
3. تشغّل `clusterItems` هناك بمعزل عن الـ UI thread.
4. تنسخ الناتج (`List<MapClusterGroup>`) رجوع للـ main isolate.

النتيجة: مهما كان حجم الحسبة، الـ UI thread فاضي طول الوقت.

### 8.3 — ليه فيه threshold (عتبة) بدل ما نستخدم `compute()` دايماً؟

فتح isolate جديد + نسخ البيانات ذهاباً وإياباً عنده **تكلفة ثابتة** (~1-3 مللي ثانية على أجهزة متوسطة). لعدد صغير من العناصر (أقل من ~80)، حساب الـ grid math نفسه أسرع من الـ 1-3ms دي — يعني استخدام `compute()` هيبقى **أبطأ** مش أسرع.

**القاعدة:**
```
لو (عدد العناصر >= isolateThreshold) → compute()  [حساب أكبر من تكلفة فتح isolate]
لو (عدد العناصر <  isolateThreshold) → نداء مباشر [الحساب نفسه أرخص من فتح isolate]
```

### 8.4 — إزاي تحدد الـ threshold المناسب لمشروعك؟

1. ابدأ بـ **80** كقيمة افتراضية معقولة (مُختبرة في هذا المشروع).
2. لو الـ pins بتاعتك أعقد هندسياً (grid أدق، `clusterRadiusPx` أصغر) → قلل العتبة (النطاق الحسابي أكبر لكل عنصر).
3. لو بتستهدف أجهزة قوية بس (تابلت/ديسكتوب) → ممكن تزوّد العتبة لأن الحساب inline سريع أصلاً.
4. **قِس فعلياً:** استخدم `Stopwatch` حوالين استدعاء `clusterItems` مباشرة (بدون compute) بأحجام مختلفة (50, 100, 200, 500 عنصر) على أضعف جهاز هدف عندك، وشوف عند كام مللي ثانية بيتخطى الـ 8-16ms.

### 8.5 — حاجات **ممنوع** إنك تحطها جوه دالة تتنفذ بـ `compute()`

| ممنوع | ليه |
|---|---|
| `LatLng` / `LatLngBounds` / أي كائن من `google_maps_flutter` | ممكن يجرّ تسجيل الـ platform channel للـ isolate الخلفي بلا داعي |
| `BuildContext` أو أي widget | مفيش Flutter engine في الـ isolate الخلفي أصلاً |
| Closures (دوال بتلمس متغيرات من بره) | `compute()` بيحتاج top-level أو static function بس |
| `Canvas` / `PictureRecorder` / أي حاجة من `dart:ui` رسم | محتاجة الـ engine's raster context، موجود بس على الـ root isolate — عشان كده `CardPinPainter` **مش** بيتنفذ جوه `compute()` |
| Singleton classes فيها state (زي `MapMarkerIconCache`) | كل isolate عنده memory منفصلة — الـ singleton مش هيبقى نفسه |

### 8.6 — لماذا رسم البيتماب (`CardPinPainter`) **مش** بيتنفذ في isolate؟

`PictureRecorder`, `Canvas`, و `Picture.toImage()` كلهم جزء من الـ Flutter **rendering engine** اللي بيعيش بس على الـ root isolate. مفيش طريقة تشغّلهم في isolate تاني. الحل البديل هنا هو **الـ caching** (الطبقة 3) — نرسم كل شكل مرة واحدة بس ونخزنه، فحتى لو الرسم نفسه على الـ main thread، هو بيحصل نادراً جداً (مرة واحدة لكل `cacheKey` فريد) مش على كل frame.

---

## 9. دليل التخصيص لمشروع جديد (Step-by-Step Checklist)

```
□ 1. أضف google_maps_flutter في pubspec.yaml + API keys (Android + iOS)
□ 2. انسخ map_clustering.dart كما هو — لا حاجة لأي تعديل (pure/generic تماماً)
□ 3. انسخ map_pin_spec.dart + card_pin_painter.dart
     → استبدل CardPinTheme بألوان/مقاسات مشروعك (أو سيبها كما هي للبدء السريع)
     → لو محتاج نوع pin جديد (مثلاً "مفضّل" بأيقونة قلب) → أضف sealed class جديد
       + case جديد في كل switch (sizeFor / anchorFor / paint)
□ 4. انسخ map_marker_icon_cache.dart كما هو (لا تعديل)
□ 5. انسخ app_google_map_view.dart — عدّل fallback lat/lng لمنطقتك
□ 6. انسخ map_cards_view_controller.dart
     → مرّر idOf/latOf/lngOf/compactSpecOf/expandedSpecOf المناسبين لـ entity مشروعك
     → اضبط isolateThreshold بعد القياس الفعلي (ابدأ بـ 80)
□ 7. اربط الـ setItems() بنظام إدارة الحالة بتاعك (Bloc/Riverpod/Provider/GetX)
     → تأكد إنه بينادَى فقط عند تغيّر القائمة (مش كل rebuild)
□ 8. ابنِ الـ screen/body: GoogleMap (ValueListenableBuilder<Set<Marker>>)
     + كارت العنصر المحدد (ValueListenableBuilder<int?>)
□ 9. اختبر: عنصر واحد / عدة عناصر متقاربة (cluster) / عدة عناصر متباعدة
□ 10. اختبر: تدوير الجهاز، تبديل اللغة (RTL)، ضعف الشبكة (صور الـ ExpandedPinSpec)
□ 11. Profile فعلي: افتح شاشة بـ 200+ عنصر وشوف مفيش jank عند الـ pan/zoom
□ 12. تأكد من dispose(): ValueNotifiers + GoogleMapController (تلقائي من GoogleMap نفسه)
```

---

## 10. مشاكل شائعة وحلولها (Troubleshooting)

| المشكلة | السبب | الحل |
|---|---|---|
| `PlatformException: Map size can't be 0` | بتحاول تعمل `animateCamera`/`getVisibleRegion` قبل ما الخريطة تتقاس فعلياً (فريم واحد بعد `onMapCreated` مش كفاية) | لف الاستدعاء بـ `try/catch` وارجع الفلاج (`_cameraFitted = false`) عشان `onCameraIdle` الجاية تعيد المحاولة — بالظبط زي الكود فوق |
| الخريطة بتعمل `rebuild` كامل مع كل حركة في الـ Bloc state | بتمرر الـ `markers` مباشرة كـ parameter من `build()` بدل `ValueListenableBuilder` | لف الـ `GoogleMap` بـ `ValueListenableBuilder<Set<Marker>>` واعزل أي state تاني بره الـ subtree ده |
| الـ pins بتتحرك/تختفي بشكل غريب أثناء الـ pan | بتعيد بناء الـ markers في `onCameraMove` (بيتنادى عشرات المرات في الثانية) | استبدلها بـ `onCameraIdle` فقط |
| نفس الصورة بتتحمّل من النت كل مرة العنصر يتحدد | مفيش caching على مستوى `MapMarkerIconCache`، أو الـ `cacheKey` بيتغيّر بدون داعي (مثلاً بتحط timestamp جواه) | تأكد إن `cacheKey` مبني من قيم مستقرة بس (نص، URL، isRtl) |
| كل الـ pins بتترسم من جديد لما تحدد عنصر واحد | بتنادي `_rebuildMarkers()` الكاملة بدل `_refreshSelectionMarkers` | استخدم الأسلوبين المنفصلين زي في `MapCardsViewController` — واحد لإعادة البناء الكامل وواحد للـ selection بس |
| `compute()` بيرمي خطأ "Invalid argument(s): Illegal argument in isolate message" | بتمرر كائن مش primitive (زي `LatLng` أو closure) جوه الـ request | تأكد كل حقول `MapClusterRequest` من النوع `int`/`double`/`String`/`TypedData` بس |
| النص معكوس أو الدائرة في الجهة الغلط تحت RTL | مفيش تفرقة بين "physically right" والاتجاه المنطقي | استخدم `isRtl` flag في كل `MapPinSpec` وابني الـ layout بناءً عليه (زي `_dotCenterX`) |
| أداء بطيء جداً حتى بعدد قليل (10-20 عنصر) | الـ `isolateThreshold` منخفض جداً فبيفتح isolate لعدد صغير | ارفع العتبة، أو تأكد إن مفيش رسم صور شبكة (`ExpandedPinSpec`) بيتكرر بدون caching |
| الـ markers مش بتستجيب للـ tap | نسيت `consumeTapEvents: true` على الـ `Marker` | أضفها لكل marker عنده `onTap` |

---

## 11. ملخص الملفات (Copy Manifest)

لنسخ هذا الباترن كاملاً لمشروع جديد، انسخ 6 ملفات بالترتيب ده:

```
1. map_clustering.dart              ← بدون أي تعديل (100% portable)
2. marker_icons/map_pin_spec.dart   ← عدّل الحقول (label/title) لو حابب
3. marker_icons/card_pin_painter.dart ← عدّل CardPinTheme بألوان مشروعك
4. marker_icons/map_marker_icon_cache.dart ← بدون أي تعديل
5. app_google_map_view.dart         ← عدّل الـ fallback coordinates
6. map_cards_view_controller.dart   ← مرّر الـ callbacks الخاصة بـ entity مشروعك
```

بعدين اكتب الـ screen/body الخاص بالفيتشر (خطوة 7 فوق) واربطه بنظام إدارة الحالة بتاعك.

---

## 12. مرجع الكود الأصلي (المشروع الحالي)

الكود المُنفَّذ فعلياً (غير المُعمَّم) موجود في:

```
lib/src/core/shared/helpers/map_clustering.dart
lib/src/core/widgets/map_widgets/app_google_map_view.dart
lib/src/core/widgets/map_widgets/app_google_map_preview.dart
lib/src/core/widgets/map_widgets/marker_icons/unit_pin_painter.dart
lib/src/core/widgets/map_widgets/marker_icons/map_marker_icon_cache.dart
lib/src/features/logic/hotels/hotel_map/presentation/controllers/hotelsmap_view_controller.dart
lib/src/features/logic/hotels/hotel_map/presentation/widgets/hotelsmap_map_section.dart
lib/src/features/logic/hotels/hotel_map/presentation/widgets/hotelsmap_selected_unit_card.dart
lib/src/features/logic/hotels/hotel_map/presentation/view/hotelsmap_screen.dart
lib/src/features/logic/hotels/hotel_map/presentation/imports/hotelsmap_imports.dart
```

استخدمها كمرجع مباشر لو حبيت تقارن التنفيذ الخاص بمشروع الفنادق (`ExploreUnitEntity`) مع النسخة المعمّمة فوق.
