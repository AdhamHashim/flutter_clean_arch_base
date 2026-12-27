import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../config/language/locale_keys.g.dart';
import '../../config/res/assets.gen.dart';
import '../../config/res/config_imports.dart';

/// A price with the Saudi riyal symbol.
class RiyalPriceText extends StatelessWidget {
  final String price;
  final TextStyle? priceTextStyle;
  final TextStyle? currencyTextStyle;

  const RiyalPriceText({
    super.key,
    required this.price,
    this.priceTextStyle,
    this.currencyTextStyle,
  });

  bool checkIfPriceOnly() {
    final regx = RegExp(r'(\d+\.\d+)');
    return regx.hasMatch(price);
  }

  String getPrice() {
    if (checkIfPriceOnly()) {
      return price;
    } else {
      return price.split(' ').firstOrNull ?? "";
    }
  }

  @override
  Widget build(BuildContext context) {
    final priceStyle = DefaultTextStyle.of(context).style.merge(priceTextStyle);
    final symbolStyle = priceStyle.merge(currencyTextStyle);
    // The symbol stands on the baseline at about the height of the digits.
    final height = (symbolStyle.fontSize ?? 14) * 0.75;
    return Text.rich(
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
      TextSpan(
        children: [
          TextSpan(text: '${getPrice()} ', style: priceTextStyle),
          WidgetSpan(
            alignment: PlaceholderAlignment.aboveBaseline,
            baseline: TextBaseline.alphabetic,
            child: SvgPicture.asset(
              AppAssets.svg.baseSvg.saudiRiyal.path,
              height: height,
              semanticsLabel: LocaleKeys.currencySar,
              colorFilter: ColorFilter.mode(
                symbolStyle.color ?? AppColors.main,
                BlendMode.srcIn,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension RiyalPrice on Text {
  Widget withRiyalPrice({
    Color? color,
    Color? priceColor,
    Color? currencyColor,
  }) {
    final finalPriceColor = priceColor ?? color;
    final finalCurrencyColor = currencyColor ?? color;

    return RiyalPriceText(
      price: data.toString(),
      priceTextStyle: finalPriceColor != null
          ? style?.copyWith(color: finalPriceColor) ??
                TextStyle(color: finalPriceColor)
          : style,
      currencyTextStyle: finalCurrencyColor != null
          ? style?.copyWith(color: finalCurrencyColor) ??
                TextStyle(color: finalCurrencyColor)
          : style,
    );
  }
}
