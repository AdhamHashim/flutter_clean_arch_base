import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_base/src/config/language/languages.dart';
import 'package:flutter_base/src/config/res/breakpoints.dart';
import 'package:flutter_base/src/config/res/config_imports.dart';
import 'package:flutter_base/src/config/themes/app_theme.dart';
import 'package:flutter_base/src/core/widgets/responsive/app_adaptive_list.dart';
import 'package:flutter_base/src/core/widgets/responsive/app_screen_scale.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/localized_widget_harness.dart';
import 'device_matrix.dart';

/// Every `*Screen` class under lib/src/features goes here with the text that
/// proves it showed its data; the last test fails when one is missing. Mock the
/// repository and register the cubits as in the feature template.
final Map<String, ({Widget Function() build, String shows})> _screens = {};

/// The real translations, so Arabic and English text widths are exercised.
Widget _host(Widget screen, {Locale locale = const Locale('en')}) =>
    EasyLocalization(
      key: ValueKey(locale),
      supportedLocales: Languages.supportLocales,
      path: 'assets/translations',
      startLocale: locale,
      fallbackLocale: const Locale('en'),
      child: Builder(
        builder: (context) => AppScreenScale(
          builder: (_) => MaterialApp(
            theme: AppTheme.light,
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: [
              ...GlobalMaterialLocalizations.delegates,
              ...context.localizationDelegates,
            ],
            home: screen,
          ),
        ),
      ),
    );

void main() {
  setUpAll(ensureLocalizedTests);

  // A bundle future cached by an earlier test never completes in the next one,
  // which would leave the screen blank and the test silently passing.
  setUp(rootBundle.clear);

  for (final screen in _screens.entries) {
    for (final device in deviceMatrix.entries) {
      for (final locale in Languages.supportLocales) {
        testWidgets('${screen.key} lays out on ${device.key} in $locale', (
          tester,
        ) async {
          useWindow(tester, device.value);
          await tester.pumpWidget(_host(screen.value.build(), locale: locale));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 600));

          expect(tester.takeException(), isNull);
          expect(find.textContaining(screen.value.shows), findsWidgets);
        });
      }
    }
  }

  testWidgets('phones keep the design scale and tablets barely grow', (
    tester,
  ) async {
    for (final device in deviceMatrix.entries) {
      useWindow(tester, device.value);
      await tester.pumpWidget(_host(const SizedBox.shrink()));
      await tester.pump();

      if (AppScale.isTablet(device.value)) {
        expect(AppSize.sW10, closeTo(11.5, .001), reason: device.key);
        expect(FontSizeManager.s10, closeTo(11.5, .001), reason: device.key);
      } else {
        expect(
          AppSize.sW10,
          closeTo(10 * device.value.width / 375, .001),
          reason: device.key,
        );
      }
    }
  });

  testWidgets('adaptive lists use more columns on a wide window', (
    tester,
  ) async {
    Future<int> cardsOnFirstRow(Size size) async {
      rootBundle.clear();
      useWindow(tester, size);
      await tester.pumpWidget(
        _host(
          Scaffold(
            body: AppAdaptiveList(
              itemCount: 9,
              spacing: 8,
              itemBuilder: (_, i) => const Card(child: SizedBox(height: 80)),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      final cards = find.byType(Card);
      final tops = [
        for (var i = 0; i < cards.evaluate().length; i++)
          tester.getTopLeft(cards.at(i)).dy,
      ];
      return tops.where((top) => top == tops.first).length;
    }

    expect(await cardsOnFirstRow(deviceMatrix['phone']!), 1);
    expect(await cardsOnFirstRow(deviceMatrix['iPad mini portrait']!), 2);
    expect(await cardsOnFirstRow(deviceMatrix['iPad 13 landscape']!), 4);
  });

  test('no screen is left out of this file', () {
    final declaration = RegExp(r'^class (\w+Screen)\b', multiLine: true);
    final declared = Directory('lib/src/features')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .expand((file) => declaration.allMatches(file.readAsStringSync()))
        .map((match) => match.group(1)!)
        .toSet();

    expect(declared.difference(_screens.keys.toSet()), isEmpty);
  });
}
