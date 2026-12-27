import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'src/config/res/config_imports.dart';
import 'src/config/themes/app_theme.dart';
import 'src/core/navigation/named_routes.dart';
import 'src/core/navigation/navigator.dart';
import 'src/core/navigation/route_generator.dart';
import 'src/core/network/cubits/connectivity_cubit.dart';
import 'src/core/network/cubits/offline_queue_cubit.dart';
import 'src/core/session/session_navigation_coordinator.dart';
import 'src/core/shared/cubits/user_cubit/user_cubit.dart';
import 'src/core/widgets/responsive/app_screen_scale.dart';

final SessionNavigationCoordinator _sessionNavigation =
    SessionNavigationCoordinator(navigatorKey: Go.navigatorKey);

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  void initState() {
    super.initState();
    // The BlocListener below only reacts to status *changes*. Session restore
    // starts right after runApp and can finish before the first frame, in which
    // case the listener would never see the transition and a signed-out user
    // would stay on the root route instead of being sent to login. Apply the
    // current state once the navigator exists.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sessionNavigation.handle(injector<UserCubit>().state);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScreenScale(
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider<UserCubit>.value(value: injector<UserCubit>()),
          BlocProvider<ConnectivityCubit>.value(
            value: injector<ConnectivityCubit>(),
          ),
          BlocProvider<OfflineQueueCubit>.value(
            value: injector<OfflineQueueCubit>(),
          ),
        ],
        child: BlocListener<UserCubit, UserState>(
          listenWhen: (previous, current) =>
              previous.userStatus != current.userStatus,
          listener: (_, state) => _sessionNavigation.handle(state),
          child: MaterialApp(
            title: ConstantManager.appName,
            debugShowCheckedModeBanner: false,
            navigatorKey: Go.navigatorKey,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.system,
            // Status/navigation bar icons follow the active theme; without
            // this they stayed dark on the dark theme.
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.systemUiStyleFor(Theme.of(context)),
              child: child ?? const SizedBox.shrink(),
            ),
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: [
              ...GlobalMaterialLocalizations.delegates,
              ...context.localizationDelegates,
            ],
            onGenerateRoute: RouterGenerator.getRoute,
            initialRoute: NamedRoutes.root.routeName,
          ),
        ),
      ),
    );
  }
}
