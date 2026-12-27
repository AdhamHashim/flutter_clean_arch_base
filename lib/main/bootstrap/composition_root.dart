import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../src/config/res/config_imports.dart';
import '../../src/config/app_config.dart';
import '../../src/core/navigation/constants/imports_constants.dart';
import '../../src/core/navigation/page_router/implementation/imports_page_router.dart';
import '../../src/core/navigation/page_router/imports_page_router_builder.dart';
import '../../src/core/navigation/transition/implementation/fade/option/fade_animation_option.dart';
import '../../src/core/network/api_endpoints.dart';
import '../../src/core/network/dio_client.dart';
import '../../src/core/session/image_cache_cleanup.dart';
import '../../src/core/session/session_cleanup.dart';
import '../../src/core/session/session_failure_coordinator.dart';
import '../../src/core/shared/cubits/user_cubit/user_cubit.dart';
import '../../src/core/shared/helpers/helpers.dart';
import '../../src/core/shared/observer/bloc_observer.dart';
import '../../src/core/shared/service_locators/setup_service_locators.dart';
import '../../src/core/widgets/exception_view.dart';
import 'app_environment.dart';

/// Builds the object graph and connects the pieces that must know each other.
void configureCompositionRoot(AppEnvironment environment) {
  final apiUri = Uri.parse(ApiEndpoints.baseUrl);
  environment.validate(apiBaseUri: apiUri, tlsPins: AppConfig.tlsPins);
  setUpServiceLocator();
  _secureNetwork(apiUri);
  _connectSession(injector<UserCubit>());
  _configureUi();
}

void _secureNetwork(Uri apiUri) {
  if (AppConfig.tlsPins.isEmpty) return;
  DioClient().enableCertificatePinning(
    AppConfig.tlsPins,
    allowedHosts: {apiUri.host},
  );
}

/// What a 401, a blocked or an inactive account does, and what is wiped when
/// the session ends.
void _connectSession(UserCubit user) {
  DioClient().onAuthFailure = user.sessionRevoked;
  SessionFailureCoordinator.instance
    ..onUnauthorized = user.sessionRevoked
    ..onBlocked = ((message) => user.markBlocked(message: message))
    ..onNeedsActivation = ((message, activationData) => user
        .markNeedsActivation(message: message, activationData: activationData));
  // Cached images may be private to the signed-in account; the next account on
  // the device must not be able to read them.
  SessionCleanupRegistry.instance.register(
    SessionCleanupHook(id: 'image_cache', action: clearImageCaches),
  );
}

void _configureUi() {
  if (kDebugMode) Bloc.observer = AppBlocObserver();
  if (kReleaseMode) ErrorWidget.builder = (_) => const ExceptionView();
  PageRouterBuilder().initAppRouter(
    config: PlatformConfig(
      android: CustomPageRouterCreator(
        parentTransition: TransitionType.fade,
        parentOptions: const FadeAnimationOptions(
          duration: Duration(milliseconds: 300),
        ),
      ),
    ),
  );
  Helpers.changeStatusbarColor(statusBarColor: Colors.transparent);
}
