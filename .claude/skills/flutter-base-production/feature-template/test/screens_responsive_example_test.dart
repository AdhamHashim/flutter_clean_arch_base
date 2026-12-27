import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_base/src/config/language/languages.dart';
import 'package:flutter_base/src/config/res/breakpoints.dart';
import 'package:flutter_base/src/config/res/config_imports.dart';
import 'package:flutter_base/src/config/themes/app_theme.dart';
import 'package:flutter_base/src/core/widgets/responsive/app_screen_scale.dart';
import 'package:flutter_base/src/features/products/domain/entities/product_entity.dart';
import 'package:flutter_base/src/features/products/domain/enums/product_status.dart';
import 'package:flutter_base/src/features/products/domain/repositories/products_repository.dart';
import 'package:flutter_base/src/features/products/domain/usecases/create_product_usecase.dart';
import 'package:flutter_base/src/features/products/domain/usecases/delete_product_usecase.dart';
import 'package:flutter_base/src/features/products/domain/usecases/get_product_details_usecase.dart';
import 'package:flutter_base/src/features/products/domain/usecases/get_products_usecase.dart';
import 'package:flutter/services.dart';
import 'package:flutter_base/src/features/products/presentation/imports/products_imports.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../core/widgets/localized_widget_harness.dart';
import 'device_matrix.dart';

class _Repo extends Mock implements ProductsRepository {}

/// Every `*Screen` class under lib/src/features must be listed here; the last
/// test of this file fails when one is missing.
final Map<String, Widget Function()> _screens = {
  'ProductsScreen': () => const ProductsScreen(),
  'ProductDetailsScreen': () => const ProductDetailsScreen(productId: 1),
};

// Long on purpose: real backend text is what breaks layouts.
const ProductEntity _product = ProductEntity(
  id: 1,
  name: 'A product with a name long enough to need more than one line',
  description: 'A description that runs over several lines on a phone. ',
  price: 1234567.5,
  status: ProductStatus.outOfStock,
);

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
  late _Repo repo;

  setUpAll(ensureLocalizedTests);

  setUp(() {
    // A bundle future cached by an earlier test never completes in the next
    // one, which would leave the screen blank and the test silently passing.
    rootBundle.clear();
    repo = _Repo();
    when(
      () => repo.watchProducts(
        page: any(named: 'page'),
        search: any(named: 'search'),
        forceRemote: any(named: 'forceRemote'),
      ),
    ).thenAnswer((_) => Stream.value(Right(List.filled(9, _product))));
    when(() => repo.watchProduct(any(), forceRemote: any(named: 'forceRemote')))
        .thenAnswer((_) => Stream.value(const Right(_product)));
    injector
      ..registerFactory<ProductsCubit>(
        () => ProductsCubit(
          GetProductsUseCase(repo),
          CreateProductUseCase(repo),
          DeleteProductUseCase(repo),
        ),
      )
      ..registerFactory<ProductDetailsCubit>(
        () => ProductDetailsCubit(GetProductDetailsUseCase(repo)),
      );
  });

  tearDown(() => injector.reset());

  for (final screen in _screens.entries) {
    for (final device in deviceMatrix.entries) {
      for (final locale in Languages.supportLocales) {
        testWidgets('${screen.key} lays out on ${device.key} in $locale', (
          tester,
        ) async {
          useWindow(tester, device.value);
          await tester.pumpWidget(_host(screen.value(), locale: locale));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 600));

          expect(tester.takeException(), isNull);
          // A screen that never showed its data proves nothing.
          expect(find.textContaining(_product.name), findsWidgets);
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

  testWidgets('the products list uses more columns on a wide window', (
    tester,
  ) async {
    Future<int> cardsOnFirstRow(Size size) async {
      rootBundle.clear();
      useWindow(tester, size);
      await tester.pumpWidget(_host(const ProductsScreen()));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      final tops = find
          .byType(Card)
          .evaluate()
          .map((e) => tester.getTopLeft(find.byWidget(e.widget)).dy)
          .toList();
      return tops.where((top) => top == tops.first).length;
    }

    expect(await cardsOnFirstRow(deviceMatrix['phone']!), 1);
    expect(await cardsOnFirstRow(deviceMatrix['iPad mini portrait']!), 2);
    expect(await cardsOnFirstRow(deviceMatrix['iPad 13 landscape']!), 3);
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
