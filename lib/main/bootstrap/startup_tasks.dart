import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../../src/config/res/config_imports.dart';
import '../../src/core/network/offline/offline_queue_manager.dart';
import '../../src/core/shared/cubits/user_cubit/user_cubit.dart';
import '../../src/core/startup/startup_coordinator.dart';
import 'app_environment.dart';
import 'composition_root.dart';
import 'revalidation_triggers.dart';

/// Everything that runs at launch, in order. A new task states how much it
/// matters: critical (before the first frame), optional, non-blocking or
/// deferred. Only what the first frame cannot do without is critical.
List<StartupTask> startupTasks(AppEnvironment environment) => [
  StartupTask(
    id: 'localization',
    kind: StartupTaskKind.critical,
    timeout: const Duration(seconds: 8),
    action: EasyLocalization.ensureInitialized,
  ),
  StartupTask(
    id: 'screen_metrics',
    kind: StartupTaskKind.critical,
    timeout: const Duration(seconds: 5),
    action: ScreenUtil.ensureScreenSize,
  ),
  StartupTask(
    id: 'composition_root',
    kind: StartupTaskKind.critical,
    action: () => configureCompositionRoot(environment),
  ),
  StartupTask(
    id: 'local_persistence',
    kind: StartupTaskKind.optional,
    timeout: const Duration(seconds: 12),
    action: _openLocalStorage,
  ),
  StartupTask(
    id: 'session_restore',
    kind: StartupTaskKind.nonBlocking,
    timeout: const Duration(seconds: 8),
    action: () => injector<UserCubit>().init(),
  ),
  StartupTask(
    id: 'revalidation_triggers',
    kind: StartupTaskKind.deferred,
    timeout: const Duration(seconds: 4),
    action: () async => listenForRevalidationTriggers(),
  ),
];

Future<void> _openLocalStorage() async {
  await Hive.initFlutter();
  await OfflineQueueManager().init();
}
