import 'package:flutter/widgets.dart';
import 'package:flutter_base/src/core/widgets/riyal_price_text.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the price with the riyal symbol in the price colour', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: RiyalPriceText(
          price: '12.50',
          priceTextStyle: TextStyle(fontSize: 20, color: Color(0xFF112233)),
        ),
      ),
    );

    final symbol = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(symbol.height, 15);
    expect(
      symbol.colorFilter,
      const ColorFilter.mode(Color(0xFF112233), BlendMode.srcIn),
    );
    expect(find.textContaining('12.50', findRichText: true), findsOneWidget);
  });
}
