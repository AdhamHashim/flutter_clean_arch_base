import 'package:flutter_base/src/core/widgets/image_widgets/image_fallback.dart';
import 'package:flutter_base/src/core/widgets/media/app_media.dart';
import 'package:flutter_base/src/core/widgets/media/app_media_models.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a picture that fails to load shows the logo', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: ImageFallback(width: 80, height: 80, shape: BoxShape.circle),
        ),
      ),
    );
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.getSize(find.byType(ImageFallback)), const Size(80, 80));
    expect(find.byType(ClipOval), findsOneWidget);
  });

  testWidgets('a missing file picture in AppMedia shows the logo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: AppMedia(
            request: AppMediaRequest(
              path: '/no/such/file.png',
              kind: AppMediaKind.image,
              source: AppMediaSource.file,
            ),
            width: 80,
            height: 80,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.byType(ImageFallback), findsOneWidget);
  });
}
