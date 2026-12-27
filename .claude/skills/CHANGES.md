# What changed in the old rules

Every old skill kept its name under a group folder. Only the edits below were made.

## NETWORK_LAYER_GUIDE -> base-architecture/rules/NETWORK_LAYER_GUIDE.md
- removed ignored build_runner flag (1)

## accessibility -> base-rtl/rules/accessibility.md
- LocaleKeys getters are already translated (1)

## api-create-postman -> base-api/rules/api-create-postman.md
- PaginatedCubit -> PaginatedAsyncCubit (2)
- old Cursor path (2)
- Cursor path -> grouped path (11)
- api-design.md wins on status codes and pagination

## api-design -> base-api/rules/api-design.md
- one pagination shape (1)

## api-pipeline -> base-architecture/rules/api-pipeline.md
- removed ignored build_runner flag (1)
- EmptyWidget -> AppStateView.empty (1)
- LocaleKeys getters are already translated (1)
- search debounce unified to 500ms (1)
- one pagination shape (1)

## bloc-patterns -> base-architecture/rules/bloc-patterns.md
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (1)
- DefaultScaffold(...) calls -> AppPageShell (1)
- ErrorView(...) -> AppErrorHandler(failure:) (3)
- LoadingButton -> AppButton (2)
- ErrorView -> AppErrorHandler (1)
- EmptyWidget -> AppStateView.empty (3)
- PaginatedCubit -> PaginatedAsyncCubit (4)
- LocaleKeys getters are already translated (5)
- old Cursor path (1)
- pagination key is data.pagination unless the backend contract says otherwise (1)

## bloc-provider-scoping -> base-architecture/rules/bloc-provider-scoping.md
- DefaultScaffold(...) calls -> AppPageShell (3)
- LocaleKeys getters are already translated (3)
- tabs: no IndexedStack
- tabs: no IndexedStack (1)
- tabs: no IndexedStack (1)
- tabs: no IndexedStack (1)

## clean-code-and-refactoring -> base-ui/rules/clean-code-and-refactoring.md
- _buildX is banned at any size (1)
- spacing SizedBox -> .szH/.szW (2)
- domain stays pure; parsing in data/models (1)

## coding-standards -> base-ui/rules/coding-standards.md
- SDK Material/Cupertino imports -> material_ui/cupertino_ui (2)
- Dart version of Flutter 3.50 (2)
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (2)
- CustomTextFiled(...) calls -> DefaultTextField (4)
- DefaultScaffold(...) calls -> AppPageShell (2)
- ErrorView(...) -> AppErrorHandler(failure:) (2)
- DefaultButton -> AppButton (1)
- CustomTextFiled -> DefaultTextField (1)
- DefaultScaffold -> AppPageShell (4)
- EmptyWidget -> AppStateView.empty (4)
- UploadImageWidget -> AppImagePickerField (2)
- CustomPinTextField -> AppOtpField (1)
- AppButton signature (2)
- generator command (2)
- lang.json entry format -> ar.json + en.json (3)
- key format (1)
- key format (1)
- key format (1)
- generator output (1)
- lang.json -> ar.json/en.json (7)
- parameters (1)
- LocaleKeys getters are already translated (19)
- LocaleKeys getters are already translated (1)
- skill path -> grouped path (2)
- search debounce unified to 500ms (1)
- notifications follow FCM + flutter_local_notifications
- no tab cache (1)
- one Directionality rule (1)
- shared entities location (1)
- domain stays pure; parsing in data/models (2)
- no forced direction around text

## design-tokens -> base-figma/rules/design-tokens.md
- font weight comes from the TextStyle extension (3)
- font weight comes from the TextStyle extension (1)

## di-and-architecture -> base-architecture/rules/di-and-architecture.md
- removed ignored build_runner flag (1)
- domain stays pure; parsing in data/models (1)

## error-handling-and-resilience -> base-architecture/rules/error-handling-and-resilience.md
- ErrorView(...) -> AppErrorHandler(failure:) (2)
- ErrorView -> AppErrorHandler (5)
- EmptyWidget -> AppStateView.empty (4)
- LocaleKeys getters are already translated (2)
- old Cursor path (1)

## examples -> base-workflow/rules/examples.md
- SDK Material/Cupertino imports -> material_ui/cupertino_ui (2)
- search debounce unified to 500ms (1)
- search debounce unified to 500ms (1)

## feature-development -> base-workflow/rules/feature-development.md
- LoadingButton -> AppButton (2)
- DefaultButton -> AppButton (1)
- CustomTextFiled -> DefaultTextField (2)
- DefaultScaffold -> AppPageShell (2)
- EmptyWidget -> AppStateView.empty (5)
- PaginatedCubit -> PaginatedAsyncCubit (2)
- UploadImageWidget -> AppImagePickerField (1)
- generator command (1)
- lang.json -> ar.json/en.json (1)
- LocaleKeys getters are already translated (4)
- old Cursor path (3)
- skill path -> grouped path (20)
- _buildX is banned at any size (1)
- pagination key is data.pagination unless the backend contract says otherwise (1)
- RTL order rule (1)
- one Directionality rule (1)
- domain stays pure; parsing in data/models (1)
- domain stays pure; parsing in data/models (1)

## feature-prompt -> base-workflow/rules/feature-prompt.md
- Dart version of Flutter 3.50 (1)
- DefaultScaffold(...) calls -> AppPageShell (1)
- LoadingButton -> AppButton (1)
- DefaultButton -> AppButton (1)
- CustomTextFiled -> DefaultTextField (1)
- DefaultScaffold -> AppPageShell (1)
- ErrorView -> AppErrorHandler (1)
- EmptyWidget -> AppStateView.empty (2)
- PaginatedCubit -> PaginatedAsyncCubit (3)
- generator command (1)
- LocaleKeys getters are already translated (1)
- _buildX is banned at any size (1)
- upload rule follows the base data source (1)
- domain stays pure; parsing in data/models (1)

## feature-prompt-full -> base-workflow/rules/feature-prompt-full.md
- Dart version of Flutter 3.50 (2)
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (1)
- CustomTextFiled(...) calls -> DefaultTextField (7)
- DefaultScaffold(...) calls -> AppPageShell (1)
- ErrorView(...) -> AppErrorHandler(failure:) (1)
- LoadingButton -> AppButton (2)
- DefaultButton -> AppButton (1)
- DefaultScaffold -> AppPageShell (1)
- ErrorView -> AppErrorHandler (1)
- EmptyWidget -> AppStateView.empty (2)
- generator command (1)
- lang.json entry format -> ar.json + en.json (2)
- lang.json -> ar.json/en.json (3)
- LocaleKeys getters are already translated (4)
- LocaleKeys getters are already translated (2)
- skill path -> grouped path (23)
- notifications follow FCM
- notifications follow FCM (1)
- no tab cache (1)
- notifications follow FCM (1)

## figma-mcp-mapping -> base-figma/rules/figma-mcp-mapping.md
- LoadingButton -> AppButton (1)
- DefaultButton -> AppButton (1)
- CustomTextFiled -> DefaultTextField (1)
- DefaultScaffold -> AppPageShell (1)
- old Cursor path (1)
- font weight comes from the TextStyle extension (3)
- font weight comes from the TextStyle extension (1)

## figma-task-extractor -> base-figma/rules/figma-task-extractor.md
- missing script (2)

## figma-to-flutter -> base-figma/rules/figma-to-flutter.md
- CustomTextFiled(...) calls -> DefaultTextField (1)
- DefaultScaffold(...) calls -> AppPageShell (1)
- ErrorView(...) -> AppErrorHandler(failure:) (1)
- LoadingButton -> AppButton (2)
- DefaultButton -> AppButton (2)
- CustomTextFiled -> DefaultTextField (1)
- DefaultScaffold -> AppPageShell (1)
- generator command (1)
- lang.json entry format -> ar.json + en.json (3)
- key format (1)
- lang.json -> ar.json/en.json (5)
- LocaleKeys getters are already translated (1)
- old Cursor path (1)
- one font size reduction rule (1)

## figma-widget-mapping -> base-figma/rules/figma-widget-mapping.md
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (1)
- CustomTextFiled(...) calls -> DefaultTextField (1)
- LoadingButton -> AppButton (1)
- DefaultButton -> AppButton (3)
- ErrorView -> AppErrorHandler (1)
- EmptyWidget -> AppStateView.empty (1)
- CustomPinTextField -> AppOtpField (1)
- AppButton signature (2)
- LocaleKeys getters are already translated (1)
- RTL order: flip only when the screenshot is mirrored
- RTL checklist (1)
- font weight mapping (1)
- font weight mapping (1)
- font weight mapping (2)
- icon container only when the asset has no background (1)
- old project font (1)

## flutter-patterns -> base-ui/rules/flutter-patterns.md
- SDK Material/Cupertino imports -> material_ui/cupertino_ui (1)
- Dart version of Flutter 3.50 (1)
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (2)
- CustomTextFiled(...) calls -> DefaultTextField (1)
- DefaultScaffold(...) calls -> AppPageShell (3)
- ErrorView(...) -> AppErrorHandler(failure:) (2)
- LoadingButton -> AppButton (8)
- DefaultButton -> AppButton (3)
- EmptyWidget -> AppStateView.empty (3)
- CustomPinTextField -> AppOtpField (1)
- AppButton signature (2)
- LocaleKeys getters are already translated (5)
- old Cursor path (3)
- old Cursor path (1)
- _buildX is banned at any size (1)
- added a note on how to read its plain Flutter examples

## form-api-pipeline -> base-architecture/rules/form-api-pipeline.md
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (3)
- CustomTextFiled(...) calls -> DefaultTextField (7)
- LoadingButton -> AppButton (6)
- DefaultButton -> AppButton (1)
- CustomTextFiled -> DefaultTextField (2)
- LocaleKeys getters are already translated (18)
- who shows the error (1)

## how-to-use-prompts -> base-workflow/rules/how-to-use-prompts.md
- PaginatedCubit -> PaginatedAsyncCubit (1)
- key format (1)
- lang.json -> ar.json/en.json (2)

## logging-and-debugging -> base-architecture/rules/logging-and-debugging.md
- unchanged

## multi-screen-flow -> base-navigation/rules/multi-screen-flow.md
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (2)
- CustomTextFiled(...) calls -> DefaultTextField (2)
- DefaultScaffold(...) calls -> AppPageShell (4)
- EmptyWidget -> AppStateView.empty (1)
- PaginatedCubit -> PaginatedAsyncCubit (1)
- LocaleKeys getters are already translated (9)
- domain stays pure; parsing in data/models (1)

## navigation-patterns -> base-navigation/rules/navigation-patterns.md
- DefaultScaffold(...) calls -> AppPageShell (1)
- tabs: no IndexedStack
- tabs: no IndexedStack (1)

## notifications -> base-architecture/rules/notifications.md
- rewritten for FCM + flutter_local_notifications (decision); architecture and golden rules kept

## performance-and-memory -> base-ui/rules/performance-and-memory.md
- LocaleKeys getters are already translated (4)
- old Cursor path (2)
- added a note on how to read its plain Flutter examples

## post-feature-review -> base-workflow/rules/post-feature-review.md
- ErrorView(...) -> AppErrorHandler(failure:) (1)
- LoadingButton -> AppButton (2)
- CustomTextFiled -> DefaultTextField (1)
- DefaultScaffold -> AppPageShell (3)
- EmptyWidget -> AppStateView.empty (1)
- PaginatedCubit -> PaginatedAsyncCubit (1)
- Cubit API name (1)
- generator command (1)
- lang.json -> ar.json/en.json (1)
- LocaleKeys getters are already translated (1)
- domain stays pure; parsing in data/models (1)

## project-guide -> base-workflow/rules/project-guide.md
- Dart version of Flutter 3.50 (2)
- LoadingButton(...) calls -> AppButton(label:, onPressed:) (1)
- CustomTextFiled(...) calls -> DefaultTextField (7)
- DefaultScaffold(...) calls -> AppPageShell (1)
- ErrorView(...) -> AppErrorHandler(failure:) (1)
- LoadingButton -> AppButton (2)
- DefaultButton -> AppButton (1)
- DefaultScaffold -> AppPageShell (1)
- ErrorView -> AppErrorHandler (1)
- EmptyWidget -> AppStateView.empty (2)
- generator command (1)
- lang.json entry format -> ar.json + en.json (2)
- lang.json -> ar.json/en.json (3)
- LocaleKeys getters are already translated (4)
- LocaleKeys getters are already translated (2)
- skill path -> grouped path (23)
- nonexistent scripts (2)
- notifications (1)
- notifications follow FCM
- notifications follow FCM (1)
- no tab cache (1)
- notifications follow FCM (1)

## pubspec-manager -> base-architecture/rules/pubspec-manager.md
- pinned versions removed (3)

## rtl-arabic -> base-rtl/rules/rtl-arabic.md
- DefaultScaffold(...) calls -> AppPageShell (1)
- DefaultScaffold -> AppPageShell (1)
- generator command (1)
- lang.json -> ar.json/en.json (2)
- LocaleKeys getters are already translated (14)
- RTL order: flip only when the screenshot is mirrored
- no forced direction on sheets/dialogs
- no forced direction on sheets/dialogs
- no forced direction around text

## scaffold-patterns -> base-ui/rules/scaffold-patterns.md
- DefaultScaffold(...) calls -> AppPageShell (1)
- DefaultScaffold -> AppPageShell (9)
- LocaleKeys getters are already translated (1)
- one Directionality rule (1)
- no forced direction on sheets/dialogs

## search-field-debounce -> base-ui/rules/search-field-debounce.md
- PaginatedCubit -> PaginatedAsyncCubit (1)
- LocaleKeys getters are already translated (2)

## widget-efficiency -> base-ui/rules/widget-efficiency.md
- LoadingButton -> AppButton (1)
- CustomTextFiled -> DefaultTextField (1)
- DefaultScaffold -> AppPageShell (1)
- tabs: no IndexedStack
- tabs: no IndexedStack (1)
- tabs: no IndexedStack (1)
- spacing SizedBox -> .szH/.szW (9)
- tabs: no IndexedStack (1)
- added a note on how to read its plain Flutter examples

- HTTP response caching (`dio_cache_interceptor`, `cache_config.dart`, `AppCacheInterceptor`) was removed. Where an older rule shows it, use `LocalCache` + `cacheFirst` in the feature's local data source.
