import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../src/config/res/config_imports.dart';
import '../../src/core/startup/startup_coordinator.dart';
import 'app_environment.dart';
import 'global_error_handlers.dart';
import 'run_application.dart';
import 'startup_failure_app.dart';
import 'startup_tasks.dart';

/// Starts the application, in this order:
///
/// 1. error handling, before anything that can throw ([installGlobalErrorHandlers]),
/// 2. the critical startup tasks, which may delay the first frame,
/// 3. the app,
/// 4. everything else in the background.
///
/// What runs in each step is listed in [startupTasks]. [onError] receives every
/// uncaught error; pass a crash reporter from the product's `main_*.dart`.
void bootstrap(AppEnvironment environment, {AppErrorReporter? onError}) {
  // The binding is initialized inside the guarded zone so `runApp` runs in the
  // same zone as `ensureInitialized`.
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    installGlobalErrorHandlers(reporter: onError);
    return _start(environment);
  }, (error, stackTrace) => reportZoneError(onError, error, stackTrace));
}

Future<void> _start(AppEnvironment environment) async {
  final coordinator = StartupCoordinator(
    startupTasks(environment),
    onBackgroundResult: _reportIfFailed,
  );

  final report = await coordinator.runCritical();
  if (!report.succeeded) {
    report.failures.forEach(_reportIfFailed);
    runApp(
      StartupFailureApp(
        onRetry: () async {
          // A failed start may have registered part of the services.
          await injector.reset();
          await _start(environment);
        },
      ),
    );
    return;
  }

  runApplication();
  coordinator.startBackground();
  unawaited(coordinator.runDeferred());
}

void _reportIfFailed(StartupTaskResult result) {
  if (result.succeeded) return;
  FlutterError.reportError(
    FlutterErrorDetails(
      exception:
          result.error ?? StateError('Startup task ${result.id} failed.'),
      stack: result.stackTrace ?? StackTrace.current,
      library: 'application bootstrap',
    ),
  );
}
