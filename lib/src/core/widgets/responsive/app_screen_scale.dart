import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../config/res/breakpoints.dart';

/// Root of the app: configures token scaling for the current window and lets
/// tablets rotate freely while phones stay in portrait.
class AppScreenScale extends StatefulWidget {
  const AppScreenScale({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  State<AppScreenScale> createState() => _AppScreenScaleState();
}

class _AppScreenScaleState extends State<AppScreenScale> {
  bool? _isTablet;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isTablet = AppScale.isTablet(MediaQuery.sizeOf(context));
    if (isTablet == _isTablet) return;
    _isTablet = isTablet;
    unawaited(
      SystemChrome.setPreferredOrientations(
        isTablet
            ? DeviceOrientation.values
            : const [
                DeviceOrientation.portraitUp,
                DeviceOrientation.portraitDown,
              ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _RebuildingScreenUtil(
      designSize: AppScale.designSizeFor(MediaQuery.sizeOf(context)),
      minTextAdapt: true,
      builder: (context, _) => widget.builder(context),
    );
  }
}

/// [SU] makes ScreenUtil rebuild private widgets too when the window changes,
/// so no token keeps the value of the previous window.
class _RebuildingScreenUtil extends ScreenUtilInit with SU {
  const _RebuildingScreenUtil({
    required super.designSize,
    required super.minTextAdapt,
    required super.builder,
  });
}
