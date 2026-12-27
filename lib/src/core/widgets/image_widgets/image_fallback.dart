import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../config/res/assets.gen.dart';

/// Shown when a picture fails to load: the app logo in the same space and shape.
/// A project replaces `assets/svg/base_svg/app_logo.svg` with its own logo.
class ImageFallback extends StatelessWidget {
  const ImageFallback({super.key, this.width, this.height, this.shape});

  final double? width;
  final double? height;
  final BoxShape? shape;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: FractionallySizedBox(
        widthFactor: 0.5,
        heightFactor: 0.5,
        child: AppAssets.svg.baseSvg.appLogo.svg(),
      ),
    );
    return Semantics(
      label: LocaleKeys.mediaLoadFailed,
      child: shape == BoxShape.circle ? ClipOval(child: box) : box,
    );
  }
}
