# Rules index

## Blocked by machine (guard, hooks, commit, CI)

| Rule id | What it refuses |
|---|---|
| `physical-direction` | Use directional APIs (EdgeInsetsDirectional, AlignmentDirectional, TextAlign.start/end). |
| `forced-direction` | Direction comes from the locale; never force it on a screen. |
| `raw-color` | Use AppColors tokens. |
| `material-icon` | Use exported assets through AppAssets + IconWidget. |
| `raw-size` | Use AppSize/AppPadding/AppCircular/FontSizeManager tokens. |
| `raw-widget` | Use AppButton / DefaultTextField / AppDropdown. |
| `raw-image` | Use AppMedia / IconWidget. |
| `build-method` | No Widget _buildX() methods: extract a widget class. |
| `set-state` | Use Cubit or ValueNotifier + ValueListenableBuilder. |
| `tab-cache` | No tab cache: each selection rebuilds and re-fetches. |
| `print` | No print(); use the redacted debug logger. |
| `refresh-indicator` | AsyncBlocBuilder / PaginatedListWidget already refresh (throttled). |
| `direct-io` | Presentation goes through use cases, never Dio or LocalCache. |
| `unsafe-parse` | Parse backend values with JsonGetters / tryParse. |
| `arch-*`, `relative-import`, `optional-package` | wrong dependency direction, package: imports of own files |
| `hardcoded-text` | literal user-facing text in a feature screen |
| `lint-suppression`, `file-too-long` | `// ignore`, files over 400 lines |
| translations | a key missing from ar.json or en.json |
| `integration-docs` | a new package without its official docs page |
| `own-state`, `own-state-view` | a feature with its own state base or hand-made loading and errors |
| `hardcoded-key` | an API key or secret written in Dart, native or CI files |
| `local-data` | a remote data source without a local one |
| visual | UI changed without a passing comparison with the design |
| `performance` | a screen not measured, over the limits, or without DevTools notes |
| `rule-review` | a feature not reviewed against every file below |
| leak tracking | a widget test that leaves an object undisposed |
| chat, calls, map | the skill's own completion checks |

## Checked by the agent's review

Everything below that is not in the table above. The guard only proves a review was recorded.

### NETWORK_LAYER_GUIDE
`base-architecture/rules/NETWORK_LAYER_GUIDE.md`

Changes: removed ignored build_runner flag (1).

- فهرس
- 1. مقدمة عامة
- 2. مفاهيم Dart 3 المستخدمة
  - 🔹 `sealed class`
  - 🔹 `final class`
  - 🔹 Switch expression
  - 🔹 Pattern matching
  - 🔹 `late final`
  - 🔹 `?` و `??` و `?.`
  - 🔹 `unawaited(...)`
- 3. Phase 1 — Foundation
  - 3.1 `api_result.dart`
  - 3.2 `app_exception.dart`
  - 3.3 `api_endpoints.dart`
- 4. Phase 2 — Parser & Status
  - 4.1 `status_code_handler.dart`
  - 4.2 `response_parser.dart`
- 5. Phase 3 — Dio Client & Interceptors
  - 5.1 `token_storage.dart`
  - 5.2 `cache_config.dart`
  - 5.3 `auth_interceptor.dart`
  - 5.4 `retry_interceptor.dart`
  - 5.5 `cache_interceptor.dart`
  - 5.6 `logging_interceptor.dart`
  - 5.7 `dio_client.dart`
- 6. Phase 4 — Cancel + Offline + Base
  - 6.1 `request_cancellation_manager.dart`
  - 6.2 `network_info.dart`
  - 6.3 `queued_operation.dart`
  - 6.4 `queued_operation.g.dart`
  - 6.5 `offline_queue_manager.dart`
  - 6.6 `base_remote_source.dart`
- 7. Phase 5 — UI + Example
  - 7.1 `app_error_handler.dart`
  - 7.2 `offline_sync_banner.dart`
  - 7.3 `user_remote_source.dart`
  - 7.4 `main.dart`
- 8. Flow كامل لـ Request
- 9. Cheat-sheet
  - استخدام BaseRemoteSource:
  - استخدام في BLoC:
  - عرض الـ error في الـ UI:
  - Offline mutation:
  - Cancel كل الـ requests عند logout:
  - حفظ token بعد login:
- 10. ملاحظات مهمة
- 11. الـ Packages المستخدمة

### accessibility
`base-rtl/rules/accessibility.md`

Changes: LocaleKeys getters are already translated (1).

- Accessibility (A11y) — Basics
  - 1. Minimum Tap Target Size
  - 2. Semantic Labels للأيقونات الهامة
  - 3. Images with Meaning
  - 4. Contrast
  - 5. Checklist (Optional لكن مفيد)

### api-create-postman
`base-api/rules/api-create-postman.md`

Changes: PaginatedCubit -> PaginatedAsyncCubit (2); old Cursor path (2); Cursor path -> grouped path (11); api-design.md wins on status codes and pagination.

- 📥 Inputs
- ⚠️ FIRST — ASK THE USER (سؤال فارق واحد)
  - "في ملف `*.postman_collection.json` من الباك اند؟"
- 🎯 Developer Mindset (الأهم — اقرأها قبل أي شغل)
- ⚡ Quick Tactical Reference (التزم بيها)
  - 📋 Postman v2.1 Collection — حقول إلزامية
  - 🌐 URL Naming Rules
  - 📦 Response Format Standard
  - 🔌 Entity / fromJson Safety
  - 🛡️ Bool Safety (CRITICAL)
  - 🧪 Service Extraction Rules (sample — full في `api-design.mdc`)
- ⚠️ Mandatory Pre-Flight Reading (إلزامي)
  - 📚 القراءة الإلزامية:
  - 🎯 القراءة الـ Conditional:
  - ✅ بعد ما تخلص (إلزامي):
- 🛠️ Workflow Entry Point
  - الـ Workflow الموحد:
- Where to Look First (skill index)
- ❌ Anti-pattern (ممنوع)

### api-design
`base-api/rules/api-design.md`

Changes: one pagination shape (1).

- When to Use
- The Pipeline (6 Steps)
- Step 1: Analyze UI — Service Extraction Rules
  - Rule 1: Multi-Section Screen → Separate Service Per Section
  - Rule 2: List Screens → Pagination Required
  - Rule 3: Multi-Step Forms → Validate Per Step + Final Create
  - Rule 4: File Uploads → Inline with Form-Data
  - Rule 5: CRUD Operations → 5 Standard Services
  - Rule 6: Toggle/Switch Endpoints
  - Rule 7: Status Change Endpoints
  - Rule 8: Unified Entities (CRITICAL)
- Step 2: Endpoint Naming Convention
  - URL Structure
  - Naming Rules
  - OTP Flow Naming Pattern
- Step 3: Postman Collection JSON Structure
  - File Location — SINGLE Collection File (MANDATORY)
  - Collection Description Standard (MANDATORY)
  - Collection Internal Structure (Multi-App with Nested Folders)
  - Folder Naming Convention
  - Rules
- Unified Response Format (CRITICAL — Must Match Backend Style)
  - Success (no data)
  - Success (with data object)
  - Success (paginated list)
  - Validation Error (422) — USES `data.items` NOT `errors`
  - Error — auth (401)
  - Error — not found (404)
  - HTTP Status Codes — ONLY THESE
  - Status Field Values
- Request Body Format (CRITICAL)
  - Body Mode Decision Table
  - When to Use Each Mode
  - Raw JSON Body Standard (Emoji-Commented Sections)
  - URL-Encoded Example
  - Form-Data Example (with files)
  - Field Description Convention (MANDATORY — Laravel Validation Format)
  - Boolean Values — Integer 1/0
- Headers (MANDATORY — Every Request)
- Endpoint Documentation Standard (MANDATORY)
  - Level 1: Simple Endpoints (GET list, GET detail, DELETE)
  - Level 2: Complex Endpoints (POST/PUT create, register, multi-step)
  - Figma Links Rule (MANDATORY for every endpoint)
- Collection Item Template
  - Response Example Naming Convention (MANDATORY)
  - Pre-Request Script Pattern (Auto-save phone from request)
  - Test Script Pattern (Auto-save token from response)
- Status Object Pattern (Rich Status/Enum Fields)
- Nested Entity / Lookup Pattern
- Computed/Label Fields Pattern
- Additional Tags Pattern
- Step 4: Add to ApiConstants
- Step 5: Entity + Cubit
  - Entity — with Rich Status Object
- Postman Collection Generation Checklist
  - Structure & Organization
  - Documentation Quality
  - Request Format
  - Response Format
  - Headers & Variables
  - Special Patterns
- Registration Form Data Endpoint Pattern (get-register-data)
- Temporary File Upload Pattern (اختياري — لو الباك اند بيدعمه)
- Auth Flow Pattern
- Query Parameters Pattern

### api-pipeline
`base-architecture/rules/api-pipeline.md`

Changes: removed ignored build_runner flag (1); EmptyWidget -> AppStateView.empty (1); LocaleKeys getters are already translated (1); search debounce unified to 500ms (1); one pagination shape (1).

- When to Use
- The Pipeline (8 Steps — Clean Architecture)
- Step 1: Read Postman Collection
- Step 2: Add to `ApiEndpoints`
- Step 3: Domain Entity (what the UI consumes)
- Step 4: Data Model + Mapper
- Step 5: DataSource (the only thing that touches the network)
  - 5a. Domain interface
  - 5b. Data implementation
  - 5c. Special request types
- Step 6: Repository (data → domain bridge)
- Step 7: UseCase + Cubit
  - 7a. UseCases (one per action)
  - 7b. Cubit (presentation — depends on UseCases only)
- Step 8: Wire DI, Connect UI, Verify
  - 8a. Run code generation
  - 8b. UI (Screen owns the cubit + ViewController lifecycle)
  - 8c. Body widget consumes the cubit via `AsyncBlocBuilder`
  - 8d. Verify checklist
- Common Mistakes
- Quick Reference Card

### bloc-patterns
`base-architecture/rules/bloc-patterns.md`

Changes: LoadingButton(...) calls -> AppButton(label:, onPressed:) (1); DefaultScaffold(...) calls -> AppPageShell (1); ErrorView(...) -> AppErrorHandler(failure:) (3); LoadingButton -> AppButton (2); ErrorView -> AppErrorHandler (1); EmptyWidget -> AppStateView.empty (3); PaginatedCubit -> PaginatedAsyncCubit (4); LocaleKeys getters are already translated (5); old Cursor path (1); pagination key is data.pagination unless the backend contract says otherwise (1).

- ⚠️ BlocConsumer / BlocListener — Strict Usage Rules (اقرأها أولاً)
  - القاعدة العامة
  - ❌ الـ Anti-patterns (ممنوع نهائياً)
  - ✅ الـ Patterns الصحيحة
  - Checklist قبل ما تكتب `BlocListener` / `BlocConsumer`
- Architecture Overview
- AsyncCubit — Base Class API
- AsyncState<T> — Sealed (Exhaustive)
- Standard Cubit Template
- CRUD Local Update Rule (NON-NEGOTIABLE)
  - CRUD Response Merge — Use API Response (CRITICAL)
  - Paginated CRUD — Add/Delete in `PaginatedAsyncCubit`
- AsyncBlocBuilder Usage
  - Sliver Version (if present)
- Multiple Cubits — MultiBlocProvider
- BlocListener — For Actions
- Pagination — PaginatedAsyncCubit
  - List Services = Always Paginated (MANDATORY)
  - PaginatedAsyncCubit Template
  - UI Widget
- AppDropdown with API — NO BlocBuilder Wrapper (CRITICAL)
  - Why?
  - ✅ CORRECT — context.watch + pass items/isLoading directly
  - ❌ FORBIDDEN — wrapping in BlocBuilder / AsyncBlocBuilder
  - Rules
- Figma State Mapping
- Entity Safety

### bloc-provider-scoping
`base-architecture/rules/bloc-provider-scoping.md`

Changes: DefaultScaffold(...) calls -> AppPageShell (3); LocaleKeys getters are already translated (3); tabs: no IndexedStack; tabs: no IndexedStack (1); tabs: no IndexedStack (1); tabs: no IndexedStack (1).

- When to Use
- Rule #1: Every Screen Creates Its Own BlocProvider
- Rule #2: Cubit Lifecycle = Screen Lifecycle
- Rule #3: Single API = Single BlocProvider
- Rule #4: Multiple APIs = MultiBlocProvider
- Rule #5: Action Cubits — NO ..fetch()
- Rule #6: Dropdown/Widget-Level BlocProvider (Isolated)
- Rule #7: Tab Screens
- Rule #8: BlocListener Placement
- Common Scoping Mistakes
- Decision Tree
- Scoping Checklist

### clean-code-and-refactoring
`base-ui/rules/clean-code-and-refactoring.md`

Changes: _buildX is banned at any size (1); spacing SizedBox -> .szH/.szW (2); domain stays pure; parsing in data/models (1).

- When to Use
- What to Do
- Output

### coding-standards
`base-ui/rules/coding-standards.md`

Changes: SDK Material/Cupertino imports -> material_ui/cupertino_ui (2); Dart version of Flutter 3.50 (2); LoadingButton(...) calls -> AppButton(label:, onPressed:) (2); CustomTextFiled(...) calls -> DefaultTextField (4); DefaultScaffold(...) calls -> AppPageShell (2); ErrorView(...) -> AppErrorHandler(failure:) (2); DefaultButton -> AppButton (1); CustomTextFiled -> DefaultTextField (1); DefaultScaffold -> AppPageShell (4); EmptyWidget -> AppStateView.empty (4); UploadImageWidget -> AppImagePickerField (2); CustomPinTextField -> AppOtpField (1); AppButton signature (2); generator command (2); lang.json entry format -> ar.json + en.json (3); key format (1); key format (1); key format (1); generator output (1); lang.json -> ar.json/en.json (7); parameters (1); LocaleKeys getters are already translated (19); LocaleKeys getters are already translated (1); skill path -> grouped path (2); search debounce unified to 500ms (1); notifications follow FCM + flutter_local_notifications; no tab cache (1); one Directionality rule (1); shared entities location (1); domain stays pure; parsing in data/models (2); no forced direction around text.

- 🚨 The Strict Six Rules (موصى بها بقوة في كل feature)
- 0. Developer Mindset — Advanced Senior Flutter Developer (الأهم)
  - 0.1 — Core Principles
  - 0.2 — Dart 3.14 — Use Modern Features
  - 0.3 — Widget Selection — Choose the Best Tool
  - 0.4 — Performance Mindset
  - 0.5 — Code Smells to Avoid
  - 0.6 — Widget Efficiency — Golden Rule (التفاصيل في `widget-efficiency` skill)
- 1. Single Import Per Feature File — Per-Feature Imports Hub
- 2. Colors → AppColors ONLY (Reuse Before Creating)
  - ⚠️ Color Reuse Rule
- 3. Sizes → AppSize / AppPadding / AppMargin / AppCircular
- 4. Text Style → Extension Chain ONLY
  - ⚠️ Font Size Adjustment (Figma → Code)
  - ⚠️ Font Weight Adjustment (Figma → Code)
- 5. Spacing → .szH / .szW Extensions ONLY (NEVER SizedBox)
- 6. Padding/Margin → Widget Extensions ONLY (NEVER Padding Widget)
- 7. Navigation → Go Class
- 8. Localization → ar.json/en.json + LocaleKeys (MANDATORY)
  - 8.0.1 — Format ملف ar.json/en.json
  - 8.0.2 — Strings مع Parameters (Variables)
  - 8.0.3 — Generate بعد أي تعديل
  - 8.0.4 — تسمية الـ Keys
  - 8.0.5 — عند قراءة تصميم من Figma MCP
  - 8.0.6 — أمثلة
  - 8.0.7 — Checklist
- 8.1. Forms → FormMixin + validateAndScroll() ALWAYS
- 8.2. Number Keyboard → toEnglishNumbers() ALWAYS
- 8.3. Fields → Validators + InputFormatters ALWAYS (Per-Field Mandatory)
  - 8.3.1 — Full Field Type Matrix
  - 8.3.2 — Display vs API Value (CRITICAL)
  - 8.3.3 — Numeric Limits (Hard Rule)
  - 8.3.4 — Currency / Price Field Pattern (Display Formatting)
  - 8.3.5 — Saudi Phone Pattern
  - 8.3.6 — Helpers Missing? Add Them.
  - 8.3.7 — Field Checklist (Run Mentally for Every Field)
- 8.4. Helpers & Shared → AUDIT BEFORE CREATING
- 8.5. Entity Safety → initial() + fromJson defaults + tryParse ALWAYS
  - Every entity MUST have:
  - tryParse rule:
- 8.6. Multiple Scrollables → CustomScrollView + Slivers (MANDATORY)
  - Why?
  - Decision Rule:
  - ✅ CORRECT — CustomScrollView with slivers:
  - ✅ CORRECT — Multi-API screen with AsyncSliverBlocBuilder:
  - ❌ FORBIDDEN — nested scrollables:
  - Sliver Quick Reference:
  - When SingleChildScrollView IS acceptable:
- 9. Screen Structure
- 10. RTL Rules — CRITICAL
  - The Core Equation:
  - Quick Forbidden List:
- 11. Core Widgets — USE BEFORE BUILDING NEW
  - 11.1 — Buttons (`core/widgets/buttons/`)
  - 11.2 — Text Fields (`core/widgets/fields/text_fields/`)
  - 11.3 — Dropdowns (`core/widgets/fields/drop_downs/`)
  - 11.4 — Dialogs & Bottom Sheets (`core/widgets/dialogs/` + `core/widgets/pickers/`)
  - 11.5 — State Handling (`core/widgets/handling_views/` + `core/widgets/tools/`)
  - 11.6 — Image Widgets (`core/widgets/image_widgets/`)
  - 11.7 — Other Widgets
  - 11.8 — Scaffold + Status Bar
- 12. Extensions — USE ALWAYS
  - 12.1 — TextStyleEx (`core/extensions/text_style_extensions.dart`)
  - 12.2 — Padding/Margin Extensions
  - 12.3 — SizedBox Helpers
  - 12.4 — Click Extension
  - 12.5 — Context Extension
- 13. Helpers — USE BEFORE WRITING CUSTOM LOGIC
  - 13.1 — Validators (`core/helpers/validators.dart`)
  - 13.2 — InputFormatters (`core/helpers/input_formatters.dart`)
  - 13.3 — Helpers (`core/helpers/helpers.dart`)
  - 13.4 — CacheService (`core/helpers/cache_service.dart`)
- 14. Navigation → Go Class (ONLY)
- 15. Network — `BaseRemoteSource.request<T>` + Repository / UseCase Pipeline
  - 15.1 — DataSource (talks to the network)
  - 15.2 — `request<T>` parameters reference
  - 15.3 — Repository (data → domain bridge)
  - 15.4 — UseCase (single-purpose, what the Cubit depends on)
  - 15.5 — Endpoints registry
  - 15.6 — Anti-patterns
- 15.7. Notifications — `NotificationManager` + `NotificationRouter`
- 16. Screen-Level Padding/Margin Adjustment (Figma → Code)
- 17. Icons — Use AppAssets As-Is (NO color, NO border, NO bg wrapper)
  - Rule 17.1 — NEVER use IconData (Icons.*)
  - Rule 17.2 — NEVER override icon color from AppAssets
  - Rule 17.3 — NEVER wrap AppAssets icon in Container with bg/border
  - Workflow بعد قراءة Figma (إلزامي)
  - القاعدة الذهبية
- 18. Network Images → CachedImage ALWAYS
- 19. Access Modifiers — ALWAYS Apply
- 20. Naming Conventions — MANDATORY
- 21. Shared Widget Reuse — AUDIT BEFORE CREATING (CRITICAL)
- 22. ViewController Class Pattern (MANDATORY — `presentation/controllers/`)
  - القاعدة الأساسية:
- 23. Icon Inside Container — Center Widget (Edge Case Only)
- 24. Section Sub-Folders — Complex Screens
- 25. Platform Configuration — Android & iOS (MANDATORY)
- 26. Package Preference — Use Existing Packages
- 27. RTL — Text Inside Components Mirroring Fix
- 28. Installed Packages — Do NOT Re-Add
- 29. Clean Code — Remove Unused Imports & Parameters (MANDATORY)
- 30. const — Add to EVERY Widget That Can Be const (MANDATORY)
- 31. Models & Enums → Entity Folder ONLY (NEVER Inside Widgets)
- 32. AppDropdown with API — NO BlocBuilder, NO Error UI (CRITICAL)
  - Why?
  - ✅ CORRECT — pass cubit/items directly, no wrapper
  - ❌ FORBIDDEN — wrapping dropdown in BlocBuilder/AsyncBlocBuilder
  - Rules
  - Multi-screen exception
- 33. Sliver vs Box — No Double-Wrap (CRITICAL)
- 34. Extensions — READ & USE Before Writing Custom Logic (CRITICAL)

### design-tokens
`base-figma/rules/design-tokens.md`

Changes: font weight comes from the TextStyle extension (3); font weight comes from the TextStyle extension (1).

- Purpose
- Token Files Location
- Figma Color → AppColors Mapping
  - ⚠️ CRITICAL: Color Reuse Policy (READ BEFORE EVERY SCREEN)
  - Close-Match Examples (USE EXISTING):
  - ❌ FORBIDDEN — Screen-Prefixed Color Names:
  - Exact Color Values (Base Palette)
  - Semantic Usage Guide (which color for what purpose):
  - Gradient Mapping
  - Shadow Mapping
- Figma Size → AppSize Mapping
  - Height Mapping
  - Width Mapping
- Figma Padding → AppPadding Mapping
- Figma Margin → AppMargin Mapping
- Figma Border Radius → AppCircular Mapping
- ⚠️ Icon Size Adjustment (Figma → Code) — CRITICAL
- Figma Font Size → FontSizeManager Mapping
  - ⚠️ CRITICAL: Font Size Adjustment Rule
  - Figma → Code Mapping Table
  - Available FontSizeManager constants
  - Example
- Figma Font Weight → FontWeightManager / TextStyleEx
- Figma Font Family
- When Figma Has Non-Standard Values
- Available Extensions (core/extensions/)
- Available Helpers (core/helpers/)
- Available Shared (core/shared/)

### di-and-architecture
`base-architecture/rules/di-and-architecture.md`

Changes: removed ignored build_runner flag (1); domain stays pure; parsing in data/models (1).

- When to Use
- What to Do
  - 1. Service Locator — `injector<T>()`
  - 2. Injectable + build_runner
  - 3. Layers Responsibility
  - 4. Endpoints — `ApiEndpoints` فقط
  - 5. Where to Put What
  - Checklist
- Output

### error-handling-and-resilience
`base-architecture/rules/error-handling-and-resilience.md`

Changes: ErrorView(...) -> AppErrorHandler(failure:) (2); ErrorView -> AppErrorHandler (5); EmptyWidget -> AppStateView.empty (4); LocaleKeys getters are already translated (2); old Cursor path (1).

- Error Handling & Resilience
  - 1. Sources of Errors
  - 2. Where to Handle Errors
  - 3. AsyncBlocBuilder / AppErrorHandler Usage
  - 4. Toasts vs In-Place Errors
  - 5. Retry Patterns
  - 6. Defensive Coding في fromJson
  - 7. Unknown / Unexpected States
  - 8. Pre-Delivery Error Checklist

### examples
`base-workflow/rules/examples.md`

Changes: SDK Material/Cupertino imports -> material_ui/cupertino_ui (2); search debounce unified to 500ms (1); search debounce unified to 500ms (1).

- فهرس
- 1. الـ Folder Structure
  - ليه الـ 3 layers؟
  - الـ data flow
- 2. Bootstrap التطبيق
  - `main.dart` — مع كل الـ providers على مستوى الـ app
- 3. Base classes
  - `AsyncState<T>` (موجود في `core/state/async_state.dart`)
  - `AsyncCubit<T>` (موجود في `core/state/async_cubit.dart`)
  - `AsyncBlocBuilder<C, T>` (موجود في `core/state/async_bloc_builder.dart`)
- Scenario 1 — GET single
  - الـ Domain — `lib/features/user/domain/entities/user.dart`
  - الـ Domain — `lib/features/user/domain/repositories/user_repository.dart`
  - الـ Data — `lib/features/user/data/models/user_model.dart`
  - الـ Data — `lib/features/user/data/datasources/user_remote_source.dart`
  - الـ Data — `lib/features/user/data/repositories/user_repository_impl.dart`
  - الـ Presentation — `lib/features/user/presentation/cubits/profile_cubit.dart`
  - الـ Presentation — `lib/features/user/presentation/screens/profile_screen.dart`
- Scenario 2 — GET list مع pagination
  - State خاص للـ pagination
  - الـ Cubit
  - الـ Screen
- Scenario 3 — POST (Create) مع offline queue
  - Repository
  - Cubit
  - Screen + Form
- Scenario 4 — PUT (Edit) + local update
  - الـ Cubit للـ list (نفس `ProductsCubit` من Scenario 2 + method جديدة)
  - Edit screen
- Scenario 5 — DELETE + confirmation
  - الـ tap في الـ UI:
- Scenario 6 — Search field
  - الـ Cubit
  - الـ RemoteSource
  - الـ UI
- Scenario 7 — Form + Validation errors (422)
  - الـ Cubit
  - الـ TextField بـ error من الـ cubit
- Scenario 8 — Login
  - الـ Listener في الـ UI
- Scenario 9 — Logout
- Scenario 10 — File upload
  - Remote source
  - Cubit + progress
  - UI
- Scenario 11 — Pull-to-refresh + Retry
- Scenario 12 — `BlocListener`
- Scenario 13 — Offline-first read
- Scenario 14 — Connectivity-aware UI
- 18. Error handling matrix
  - Template للتعامل
- 19. القواعد اللي مينفعش تكسرها
  - ✅ افعل
  - ❌ لا تفعل
- 20. Cheat-sheet

### feature-development
`base-workflow/rules/feature-development.md`

Changes: LoadingButton -> AppButton (2); DefaultButton -> AppButton (1); CustomTextFiled -> DefaultTextField (2); DefaultScaffold -> AppPageShell (2); EmptyWidget -> AppStateView.empty (5); PaginatedCubit -> PaginatedAsyncCubit (2); UploadImageWidget -> AppImagePickerField (1); generator command (1); lang.json -> ar.json/en.json (1); LocaleKeys getters are already translated (4); old Cursor path (3); skill path -> grouped path (20); _buildX is banned at any size (1); pagination key is data.pagination unless the backend contract says otherwise (1); RTL order rule (1); one Directionality rule (1); domain stays pure; parsing in data/models (1); domain stays pure; parsing in data/models (1).

- 🚨 Strict Six Rules (تطبّق في كل feature)
- Folder Structure (لكل feature — Clean Architecture كاملة)
- ⚠️ Mandatory Pre-Flight Reading (إلزامي قبل أي feature جديد)
  - 📚 القراءة الإلزامية (لكل feature جديد — بالترتيب):
  - 🎯 القراءة الـ Conditional (حسب نوع الفيتشر):
  - ✅ بعد ما تخلص الـ Feature (إلزامي):
  - 🔍 Trigger Rules — متى تقرأ إيه:
- ⚠️ MCP Critical Rules
  - Figma MCP:
  - Postman MCP:
  - RTL — Mandatory Check on EVERY Screen:
- PHASE 1 — Audit Before Build
  - Check config/ before writing any value:
  - Check core/ before building any widget:
- PHASE 2 — Figma Analysis
  - Read ALL screens for the feature:
  - For every Figma value:
- PHASE 3 — API / Entity Rules
  - ⚠️ Entity Safety Summary (NON-NEGOTIABLE):
- PHASE 4 — Feature Folder Structure
- PHASE 5 — Cubit Pattern
  - Standard Cubit
  - ⚠️ CRUD Local Update Rule (NON-NEGOTIABLE)
  - RefreshIndicator — MANDATORY on All Data Screens
  - Empty Sections → Hide When No Data (Multi-Section Screens)
  - Isolate for Heavy Screens (Performance Optimization)
- PHASE 6 — Localization
- PHASE 7 — Pre-Delivery Checklist

### feature-prompt
`base-workflow/rules/feature-prompt.md`

Changes: Dart version of Flutter 3.50 (1); DefaultScaffold(...) calls -> AppPageShell (1); LoadingButton -> AppButton (1); DefaultButton -> AppButton (1); CustomTextFiled -> DefaultTextField (1); DefaultScaffold -> AppPageShell (1); ErrorView -> AppErrorHandler (1); EmptyWidget -> AppStateView.empty (2); PaginatedCubit -> PaginatedAsyncCubit (3); generator command (1); LocaleKeys getters are already translated (1); _buildX is banned at any size (1); upload rule follows the base data source (1); domain stays pure; parsing in data/models (1).

- 🚨 The Strict Six Rules (تطبّق في كل feature)
- 🎯 STEP 0 — Mindset & Non-Negotiables (اقرأها قبل أي حاجة تانية)
  - 1. أنت Advanced Senior Flutter Developer
  - 2. Dart 3.14
  - 3. BlocConsumer / BlocListener — للضرورة القصوى فقط
  - 4. RTL — التصميم بيتقرا من اليمين للشمال
  - 5. Widget Building — Best Practices
- ⚠️ FIRST — ASK THE USER (سؤالين):
  - Path A: EXISTING_POSTMAN (عندي Postman جاهز)
  - Path B: AUTO_GENERATE (ولّدلي الـ API من Figma)

### feature-prompt-full
`base-workflow/rules/feature-prompt-full.md`

Changes: Dart version of Flutter 3.50 (2); LoadingButton(...) calls -> AppButton(label:, onPressed:) (1); CustomTextFiled(...) calls -> DefaultTextField (7); DefaultScaffold(...) calls -> AppPageShell (1); ErrorView(...) -> AppErrorHandler(failure:) (1); LoadingButton -> AppButton (2); DefaultButton -> AppButton (1); DefaultScaffold -> AppPageShell (1); ErrorView -> AppErrorHandler (1); EmptyWidget -> AppStateView.empty (2); generator command (1); lang.json entry format -> ar.json + en.json (2); lang.json -> ar.json/en.json (3); LocaleKeys getters are already translated (4); LocaleKeys getters are already translated (2); skill path -> grouped path (23); notifications follow FCM; notifications follow FCM (1); no tab cache (1); notifications follow FCM (1).

- 📥 Inputs (املأها قبل ما تبدأ)
- ⚠️ FIRST — ASK THE USER (سؤالين فارقين)
  - 1. "عاوز تصميم UI بس ولا UI + API مع بعض؟"
  - 2. (لو UI + API) "عندك Postman Collection جاهزة ولا أولّدلك الـ API؟"
  - ملخص الأوضاع:
- 🎯 Developer Mindset (الأهم — اقرأها قبل أي شغل)
  - What this means in practice:
  - Tech baseline:
- Project at a Glance
- Folder Structure
  - Core Widgets Catalog (`lib/src/core/widgets/`)
- Non-Negotiable Conventions
- 🚨 Strict Six Rules (موصى بها بقوة — تطبّق على كل feature جديد)
- Quick Tactical Reference (التزم بيها بدون ما تفتح skills)
  - 🎨 Tokens & Values (No raw values)
  - 📐 Spacing & Padding (Extensions only — مش widgets)
  - ✍️ Text Style (Extension chain only)
  - 🧩 Core Widgets (use first, never reinvent)
  - 🎯 AppDropdown with API — NO BlocBuilder Wrapping (CRITICAL)
  - 🖼️ Icons — NO Color, NO IconData, NO Wrapper (CRITICAL)
  - 🧭 Navigation (Go only — never Navigator)
  - 🔌 State (AsyncCubit + UseCase + local CRUD updates)
  - 🛡️ Entity Safety (every entity, no exceptions)
  - 🛡️ Field Validation & InputFormatters (Per-Field Mandatory)
  - 💰 Currency / Price Field — Display vs API
  - 📞 Saudi Phone — Canonical Format Before API
  - 🔢 Numeric Limits (إلزامي لكل numeric field)
  - ❌ Field Anti-patterns
  - 🔧 Missing Helpers? Add Them (Don't Fake It)
  - 📋 Field Checklist (لكل field في كل شاشة)
  - 📝 Forms (FormMixin + validateAndScroll + AppButton)
  - 📜 Scrolling (multi-section → Slivers)
  - 🌐 RTL Quick Checklist
  - 🎮 ViewController (في `presentation/controllers/` — ممنوع setState في الـ View)
  - 🌍 Localization (ar.json/en.json format)
  - 🌐 Networking — `BaseRemoteSource.request<T>` (single entry point)
  - 🔔 Notifications — FCM + flutter_local_notifications
  - 🔒 Code Hygiene
  - 🧱 Widget Efficiency — Golden Rule (التفاصيل في `widget-efficiency` skill)
- ⚠️ Mandatory Pre-Flight Reading (إلزامي قبل أي feature جديد)
  - 📚 القراءة الإلزامية (لكل feature جديد — اقرأها بالترتيب):
  - 🎯 القراءة الـ Conditional (حسب نوع الفيتشر):
  - ✅ بعد ما تخلص الـ Feature (إلزامي):
  - 🔍 Trigger Rules — متى تقرأ إيه:
  - ❌ Anti-pattern (ممنوع):
  - الـ Workflow الموحد:
- Workflow Entry Point
- Skills Sync
- Where to Look First

### figma-mcp-mapping
`base-figma/rules/figma-mcp-mapping.md`

Changes: LoadingButton -> AppButton (1); DefaultButton -> AppButton (1); CustomTextFiled -> DefaultTextField (1); DefaultScaffold -> AppPageShell (1); old Cursor path (1); font weight comes from the TextStyle extension (3); font weight comes from the TextStyle extension (1).

- ⚠️ RTL Conversion
- ⚠️ Screen-Level Padding/Margin Adjustment (Figma → Code)
- ⚠️ RTL Section Verification (Figma MCP Reading — CRITICAL)
- ⚠️ Icons — Use AppAssets As-Is (NO color, NO wrapper)
- Reading Figma Nodes
- Color Mapping
- Size Mapping
- Padding Mapping
- Border Radius Mapping
- Font Mapping
  - ⚠️ Font Size Adjustment Rule (MANDATORY)
- Widget Mapping

### figma-task-extractor
`base-figma/rules/figma-task-extractor.md`

Changes: missing script (2).

- Purpose
- When to Use
- Workflow — 3 Phases
  - PHASE 1: Extract Screens from Figma
  - PHASE 2: Generate Task Files
  - PHASE 3: Execute Tasks Sequentially
- Screen Name → Feature Name Conversion
- Filtering Rules — Which Frames to Include
- Script Alternative
- Quick Reference — MCP Tools Used

### figma-to-flutter
`base-figma/rules/figma-to-flutter.md`

Changes: CustomTextFiled(...) calls -> DefaultTextField (1); DefaultScaffold(...) calls -> AppPageShell (1); ErrorView(...) -> AppErrorHandler(failure:) (1); LoadingButton -> AppButton (2); DefaultButton -> AppButton (2); CustomTextFiled -> DefaultTextField (1); DefaultScaffold -> AppPageShell (1); generator command (1); lang.json entry format -> ar.json + en.json (3); key format (1); lang.json -> ar.json/en.json (5); LocaleKeys getters are already translated (1); old Cursor path (1); one font size reduction rule (1).

- Purpose
- ⚠️ POST-FIGMA RULES — اقرأها بعد ما تشوف الديزاين
  - Rule 1: Icons — Use AppAssets As-Is (CRITICAL)
  - Rule 2: AppDropdown with API — NO BlocBuilder Wrapper (CRITICAL)
- Phase 1: Read Figma Node via MCP
- Phase 2: Figma MCP Safety Checks
  - Screen-Level Padding Adjustment
  - RTL Section Verification (CRITICAL)
  - Icon Background Check
  - Figma Hidden Layers Warning (CRITICAL)
- Phase 2.5: Text Extraction → ar.json/en.json (MANDATORY)
  - Steps:
  - Format:
  - ⚠️ لا تتجاوز أي نص:
- Phase 3: Mapping Workflow
  - Colors
  - Sizes & Spacing
  - Text Styles
  - Widget Mapping
- Phase 4: Pixel Accuracy Checklist

### figma-widget-mapping
`base-figma/rules/figma-widget-mapping.md`

Changes: LoadingButton(...) calls -> AppButton(label:, onPressed:) (1); CustomTextFiled(...) calls -> DefaultTextField (1); LoadingButton -> AppButton (1); DefaultButton -> AppButton (3); ErrorView -> AppErrorHandler (1); EmptyWidget -> AppStateView.empty (1); CustomPinTextField -> AppOtpField (1); AppButton signature (2); LocaleKeys getters are already translated (1); RTL order: flip only when the screenshot is mirrored; RTL checklist (1); font weight mapping (1); font weight mapping (1); font weight mapping (2); icon container only when the asset has no background (1); old project font (1).

- When to Use
- Master Mapping Table
  - Layout & Structure
  - Auto-Layout to Flex Properties
  - Spacing & Padding
  - Text
  - Images & Icons
  - Interactive Elements
  - Cards & Containers
  - Lists & Scrolling
  - Overlays & Popups
  - States (Figma Variants)
- RTL Conversion Rules (Figma MCP to Code)
- Figma Hidden Layers (CRITICAL)
- Conversion Checklist

### flutter-patterns
`base-ui/rules/flutter-patterns.md`

Changes: SDK Material/Cupertino imports -> material_ui/cupertino_ui (1); Dart version of Flutter 3.50 (1); LoadingButton(...) calls -> AppButton(label:, onPressed:) (2); CustomTextFiled(...) calls -> DefaultTextField (1); DefaultScaffold(...) calls -> AppPageShell (3); ErrorView(...) -> AppErrorHandler(failure:) (2); LoadingButton -> AppButton (8); DefaultButton -> AppButton (3); EmptyWidget -> AppStateView.empty (3); CustomPinTextField -> AppOtpField (1); AppButton signature (2); LocaleKeys getters are already translated (5); old Cursor path (3); old Cursor path (1); _buildX is banned at any size (1); added a note on how to read its plain Flutter examples.

- Purpose
- 🎯 Senior Widget Building — Best Practices
  - القواعد الذهبية
  - Dart 3.14 في الـ Widgets
  - Widget Selection Cheat Sheet
  - Anti-patterns (Senior لازم يتجنبهم)
- File Structure — Clean Architecture per Feature (MANDATORY)
- <feature>_imports.dart Part Ordering
- Shared Widget Reuse — AUDIT BEFORE CREATING
- Key Widget Quick Reference
- Screen Pattern
  - Standard pattern (Screen with ViewController + Cubit — the common case)
  - Pure-read pattern (no ViewController, no controllers — rare)
- Body Pattern — RefreshIndicator + AsyncBlocBuilder
- Multi-Section → CustomScrollView + Slivers
- ViewController Class Pattern (MANDATORY)
  - Why?
  - ✅ CORRECT — ViewController class
  - ✅ CORRECT — View uses ViewController object
  - ❌ FORBIDDEN — Controllers/logic directly in View
  - ViewController Rules:
- AppButton — Golden Path (Form Submits)
- Icons — Use AppAssets As-Is (NO color, NO wrapper) — CRITICAL
- Section Sub-Folders — For Complex Screens
- Cubit, Entity & Form Patterns

### form-api-pipeline
`base-architecture/rules/form-api-pipeline.md`

Changes: LoadingButton(...) calls -> AppButton(label:, onPressed:) (3); CustomTextFiled(...) calls -> DefaultTextField (7); LoadingButton -> AppButton (6); DefaultButton -> AppButton (1); CustomTextFiled -> DefaultTextField (2); LocaleKeys getters are already translated (18); who shows the error (1).

- When to Use
- ⚠️ Field-Specific Validation & Formatting (اقرأها قبل أي form)
  - Field Rules Matrix (لكل نوع field)
  - Currency / Price — Display vs API (CRITICAL)
  - Saudi Phone — Always Normalize Before API
  - Anti-patterns (Form Field Red Flags)
  - Field Checklist (run for EVERY field in EVERY form)
- The Pipeline (8 Steps)
- Step 1: ViewController
- Step 2: Params Class
  - Standard JSON Body:
  - FormData (with file upload):
- Step 3: Submit Cubit
  - POST (Create):
  - PUT (Edit):
  - Action-only (no entity returned — return Unit):
- Step 4: Form Widget
- Step 5: Screen with FormMixin
- Step 6: AppButton Connection
- Validation Patterns
- Success & Error Handling
- Form Pipeline Checklist

### how-to-use-prompts
`base-workflow/rules/how-to-use-prompts.md`

Changes: PaginatedCubit -> PaginatedAsyncCubit (1); key format (1); lang.json -> ar.json/en.json (2).

- 🆕 إيه اللي اتغيّر في الـ Refactor
- Claude Code
  - المفاهيم الأساسية
  - CLAUDE.md — الملف الأساسي
  - بدء فيشتر جديد
  - الـ Skills المتاحة (34 skill)
  - Hooks — الأوامر التلقائية
  - Pre-commit hook (مهم بعد الـ refactor)
  - MCP Servers — الربط بالأدوات الخارجية
- Cursor
  - المفاهيم الأساسية
  - كيف الـ Rules بتشتغل بعد الـ refactor
  - بدء فيشتر جديد
  - Agent Mode
  - Context (@mentions)
  - مهم: ممنوع تعدّل في `.cursor/rules/` مباشرة
- الفرق بين الاتنين
- نصائح عامة لأفضل نتيجة
  - لـ Claude Code:
  - لـ Cursor:
  - Workflow عام:
- Sync Script Reference
- مصادر ومراجع
- الـ Skills الجديدة (Phase 5 + 7 من الـ refactor)

### logging-and-debugging
`base-architecture/rules/logging-and-debugging.md`

Changes: unchanged.

- Logging & Debugging
  - 1. No `print` in Final Code
  - 2. Bloc / Cubit Observability
  - 3. Debug Utilities
  - 4. Error Logging
  - 5. Checklist

### multi-screen-flow
`base-navigation/rules/multi-screen-flow.md`

Changes: LoadingButton(...) calls -> AppButton(label:, onPressed:) (2); CustomTextFiled(...) calls -> DefaultTextField (2); DefaultScaffold(...) calls -> AppPageShell (4); EmptyWidget -> AppStateView.empty (1); PaginatedCubit -> PaginatedAsyncCubit (1); LocaleKeys getters are already translated (9); domain stays pure; parsing in data/models (1).

- When to Use
- Flow Overview
- Complete Example: Products Feature (4 Screens)
  - File Structure
  - Screen 1: Products List
  - Screen 2: Product Detail
  - Screen 3: Create Product
  - Screen 4: Edit Product
- Data Flow Summary
- List Cubit Methods
- Shared Form Widget Pattern
- Screen Linking Checklist

### navigation-patterns
`base-navigation/rules/navigation-patterns.md`

Changes: DefaultScaffold(...) calls -> AppPageShell (1); tabs: no IndexedStack; tabs: no IndexedStack (1).

- When to Use
- Navigation API — Quick Reference
- Pattern 1: Simple Navigation (No Arguments)
- Pattern 2: Navigation with Arguments
  - What to pass as argument:
- Pattern 3: Back with Result (CRITICAL)
  - Scenario: Create screen → returns new item to list
  - Scenario: Edit screen → returns updated item
  - Scenario: Delete from detail → notify list
- Pattern 4: Refresh Parent Without Back-with-Result
- Pattern 5: Tab Navigation (BottomNavBar)
- Pattern 6: Replace Screen (Auth Flow)
- Transition Types
- Navigation Checklist

### notifications
`base-architecture/rules/notifications.md`

Changes: rewritten for FCM + flutter_local_notifications (decision); architecture and golden rules kept.

- Architecture
- Bootstrap order
- Sealed action: the only source of truth for taps
- Adding a notification type
- Golden rules
- Native setup and checks

### performance-and-memory
`base-ui/rules/performance-and-memory.md`

Changes: LocaleKeys getters are already translated (4); old Cursor path (2); added a note on how to read its plain Flutter examples.

- Performance & Memory — Core Rules
  - 1. Const Everywhere Possible
  - 2. List & Grid Performance
  - 3. Heavy JSON Parsing
  - 4. Avoid Unnecessary Rebuilds
- Memory & Lifecycle — No Leaks
  - 5. Always Dispose Controllers
  - 6. mounted قبل setState بعد async
  - 7. Use Cubit/Bloc Instead of Keeping Heavy State in Widgets
- Quick Checklist (Per Feature)

### post-feature-review
`base-workflow/rules/post-feature-review.md`

Changes: ErrorView(...) -> AppErrorHandler(failure:) (1); LoadingButton -> AppButton (2); CustomTextFiled -> DefaultTextField (1); DefaultScaffold -> AppPageShell (3); EmptyWidget -> AppStateView.empty (1); PaginatedCubit -> PaginatedAsyncCubit (1); Cubit API name (1); generator command (1); lang.json -> ar.json/en.json (1); LocaleKeys getters are already translated (1); domain stays pure; parsing in data/models (1).

- When to Use
- Review Process
- 1. Critical Issues (Must Fix — يوقف التسليم)
  - 1.1 Crashes & Exceptions
  - 1.2 Data Loss & State Bugs
  - 1.3 Security
- 2. Architecture Compliance
  - 2.1 Clean Architecture Layers
  - 2.2 Part-of System
  - 2.3 DI & Injectable
  - 2.4 Feature Structure
- 3. State Management
  - 3.1 Cubit Patterns
  - 3.2 ViewController Pattern (MANDATORY — ممنوع خرقها)
  - 3.3 BlocListener Usage
- 4. Widget Quality
  - 4.1 Widget Splitting (MANDATORY)
  - 4.2 Widget Reuse
  - 4.3 Core Widget Usage
  - 4.4 Scaffold & Status Bar
  - 4.5 Clean Code Quality
- 5. RTL Compliance
  - 5.1 Forbidden APIs
  - 5.2 Layout Direction
  - 5.3 Figma MCP RTL Verification (CRITICAL)
- 6. Forms & Validation
- 7. Error Handling
- 8. Performance & Memory
  - 8.1 Memory Leaks
  - 8.2 Performance
  - 8.3 Lists
- 9. Design Token Compliance
- 10. Localization
- 11. Search Fields (if applicable)
- 12. Platform & Packages (if applicable)
- Action Plan
  - After Review:
  - Output Format:
- Developer Assessment

### project-guide
`base-workflow/rules/project-guide.md`

Changes: Dart version of Flutter 3.50 (2); LoadingButton(...) calls -> AppButton(label:, onPressed:) (1); CustomTextFiled(...) calls -> DefaultTextField (7); DefaultScaffold(...) calls -> AppPageShell (1); ErrorView(...) -> AppErrorHandler(failure:) (1); LoadingButton -> AppButton (2); DefaultButton -> AppButton (1); DefaultScaffold -> AppPageShell (1); ErrorView -> AppErrorHandler (1); EmptyWidget -> AppStateView.empty (2); generator command (1); lang.json entry format -> ar.json + en.json (2); lang.json -> ar.json/en.json (3); LocaleKeys getters are already translated (4); LocaleKeys getters are already translated (2); skill path -> grouped path (23); nonexistent scripts (2); notifications (1); notifications follow FCM; notifications follow FCM (1); no tab cache (1); notifications follow FCM (1).

- 🎯 Developer Mindset (الأهم — اقرأها قبل أي شغل)
  - What this means in practice:
  - Tech baseline:
- Project at a Glance
- Folder Structure
  - Core Widgets Catalog (`lib/src/core/widgets/`)
- Non-Negotiable Conventions
- 🚨 Strict Six Rules (موصى بها بقوة — تطبّق على كل feature جديد)
- Quick Tactical Reference (التزم بيها بدون ما تفتح skills)
  - 🎨 Tokens & Values (No raw values)
  - 📐 Spacing & Padding (Extensions only — مش widgets)
  - ✍️ Text Style (Extension chain only)
  - 🧩 Core Widgets (use first, never reinvent)
  - 🎯 AppDropdown with API — NO BlocBuilder Wrapping (CRITICAL)
  - 🖼️ Icons — NO Color, NO IconData, NO Wrapper (CRITICAL)
  - 🧭 Navigation (Go only — never Navigator)
  - 🔌 State (AsyncCubit + UseCase + local CRUD updates)
  - 🛡️ Entity Safety (every entity, no exceptions)
  - 🛡️ Field Validation & InputFormatters (Per-Field Mandatory)
  - 💰 Currency / Price Field — Display vs API
  - 📞 Saudi Phone — Canonical Format Before API
  - 🔢 Numeric Limits (إلزامي لكل numeric field)
  - ❌ Field Anti-patterns
  - 🔧 Missing Helpers? Add Them (Don't Fake It)
  - 📋 Field Checklist (لكل field في كل شاشة)
  - 📝 Forms (FormMixin + validateAndScroll + AppButton)
  - 📜 Scrolling (multi-section → Slivers)
  - 🌐 RTL Quick Checklist
  - 🎮 ViewController (في `presentation/controllers/` — ممنوع setState في الـ View)
  - 🌍 Localization (ar.json/en.json format)
  - 🌐 Networking — `BaseRemoteSource.request<T>` (single entry point)
  - 🔔 Notifications — FCM + flutter_local_notifications
  - 🔒 Code Hygiene
  - 🧱 Widget Efficiency — Golden Rule (التفاصيل في `widget-efficiency` skill)
- ⚠️ Mandatory Pre-Flight Reading (إلزامي قبل أي feature جديد)
  - 📚 القراءة الإلزامية (لكل feature جديد — اقرأها بالترتيب):
  - 🎯 القراءة الـ Conditional (حسب نوع الفيتشر):
  - ✅ بعد ما تخلص الـ Feature (إلزامي):
  - 🔍 Trigger Rules — متى تقرأ إيه:
  - ❌ Anti-pattern (ممنوع):
  - الـ Workflow الموحد:
- Workflow Entry Point
- Skills Sync
- Where to Look First

### pubspec-manager
`base-architecture/rules/pubspec-manager.md`

Changes: pinned versions removed (3).

- Purpose
- Step 1: Check What's Already Installed
- Step 2: Detect Required Packages from Figma Design
- Step 3: Add Missing Package
  - 3a. Find latest stable version
  - 3b. Add to correct section in pubspec.yaml
  - 3c. Run flutter pub get
  - 3d. Verify installation
- Step 4: Platform-Specific Setup Reminders
- Step 5: Import in Dart File
- Step 6: Platform Configuration — Android & iOS (MANDATORY)
  - Android — `android/app/src/main/AndroidManifest.xml`
  - iOS — `ios/Runner/Info.plist`
  - iOS — Google Maps Setup (`ios/Runner/AppDelegate.swift`)
- Step 7: Method Channels over permission_handler (PREFERRED)
- Step 8: Use Packages When Available (DON'T Build from Scratch)
- Workflow for AI Agent

### rtl-arabic
`base-rtl/rules/rtl-arabic.md`

Changes: DefaultScaffold(...) calls -> AppPageShell (1); DefaultScaffold -> AppPageShell (1); generator command (1); lang.json -> ar.json/en.json (2); LocaleKeys getters are already translated (14); RTL order: flip only when the screenshot is mirrored; no forced direction on sheets/dialogs; no forced direction on sheets/dialogs; no forced direction around text.

- 🚨 الأولوية القصوى — اقرأ الـ Layout من اليمين للشمال (Non-Negotiable)
  - القاعدة الذهبية الواحدة
  - Mental Model (احفظها)
  - Common Senior Mistakes (لا تقع فيهم)
  - Card / Section Build Checklist (لكل widget أفقي)
  - القاعدة لما تشك
- Project Language Setup
- Language Files
- Font — Expo Arabic
- ⚠️ THE MOST IMPORTANT RULE — Layout Mirroring Prevention
  - The Core Equation (memorize this):
  - ⚠️ Figma MCP Reading Direction — القاعدة الأهم (CRITICAL)
  - ⚠️ Card Content RTL — Line-by-Line Verification (CRITICAL)
- RTL Rules for Flutter_Base
  - Rule 1 — Column: Text Alignment (Most Common Issue)
  - Rule 2 — Row: Children Order
  - Rule 3 — Stack + Positioned → Always PositionedDirectional
  - Rule 4 — Align → Always AlignmentDirectional
  - Rule 5 — Text Alignment
  - Rule 6 — Padding/Margin → Use Directional Extensions
  - Rule 7 — Forbidden List (NEVER use in this project)
  - Rule 8 — Figma `left` Values → Flutter Conversion
  - Rule 9 — Localize All Text
  - Rule 10 — Add ALL Strings to Translation Files (NO EXCEPTIONS)
- Rule 11 — AppBar, BottomSheet, Dialog RTL (CRITICAL)
- Rule 12 — Text Directionality Inside Components (CRITICAL)
- RTL Diagnostic Workflow (MANDATORY for Every Section)
- Directionality Wrapper — Exceptions List (CRITICAL)
- Figma Arabic Text Detection
- Language Switching (already in base)

### scaffold-patterns
`base-ui/rules/scaffold-patterns.md`

Changes: DefaultScaffold(...) calls -> AppPageShell (1); DefaultScaffold -> AppPageShell (9); LocaleKeys getters are already translated (1); one Directionality rule (1); no forced direction on sheets/dialogs.

- The 3 Scaffold Types — Choose Correctly EVERY Time
- Rule 1: Inner Screens → AppPageShell ONLY
- Rule 2: Auth Screens → Plain Scaffold + SafeArea (No AppBar)
- Rule 3: Status Bar Color MUST Match AppBar Color
  - Auto-handled by AppPageShell:
  - Manual for other screens:
  - Quick decision:
- Rule 4: Status Bar Restoration on Navigation
- Rule 5: AppBar, BottomSheet, Dialog — RTL Check (MANDATORY)
- Quick Forbidden List

### search-field-debounce
`base-ui/rules/search-field-debounce.md`

Changes: PaginatedCubit -> PaginatedAsyncCubit (1); LocaleKeys getters are already translated (2).

- When to Use
- What to Do
  - الـ Search Field Widget
  - ViewController (recommended — keeps widget clean)
  - Widget Usage (StatefulWidget)
  - Cubit Search Support
  - Required Imports (in `<feature>_imports.dart`)
  - Checklist
- Output

### widget-efficiency
`base-ui/rules/widget-efficiency.md`

Changes: LoadingButton -> AppButton (1); CustomTextFiled -> DefaultTextField (1); DefaultScaffold -> AppPageShell (1); tabs: no IndexedStack; tabs: no IndexedStack (1); tabs: no IndexedStack (1); spacing SizedBox -> .szH/.szW (9); tabs: no IndexedStack (1); added a note on how to read its plain Flutter examples.

- كيف تستخدم الـ skill ده
- علاقته بـ Flutter_Base
- Core Principle: "Use the widget's own attributes before adding any wrapper"
- THE GOLDEN RULE
- 1.1 Padding — Use the Widget's Own Attribute
- 1.2 Margin — Use the Widget's Own Attribute
- 1.3 Column / Row Spacing — Use spacing Attribute (Flutter 3.7+)
- 1.4 Wrap Spacing — Use spacing + runSpacing (NOT SizedBox between items)
- 1.5 Flex Space — Spacer vs Expanded(SizedBox)
- 1.6 Alignment — Use Widget's Own alignment Attribute
- 1.7 Sizing — SizedBox vs Container
- 1.8 Aspect Ratio
- 1.9 Flexible Proportional Sizing
- 1.10 Intrinsic Sizing — Use Sparingly (Expensive)
- 2.1 Border Radius + Clipping
- 2.2 Shadows + Borders — Container decoration, Not Stack
- 2.3 Opacity — Avoid Opacity Widget for Single-Color Widgets
- 2.4 Background Color
- 2.5 Gradient
- 2.6 Blur / Frosted Glass
- 3.1 Built-in Tap — Always Use onTap/onPressed First
- 3.2 InkWell vs GestureDetector
- 3.3 Swipe Actions — Dismissible
- 3.4 Long Press Menu — Use ContextMenuController or PopupMenuButton
- 4.1 Text Attributes — Don't Wrap for Basic Styling
- 4.2 Mixed Inline Styles — Text.rich, Not Row of Texts
- 4.3 Selectable Text
- 4.4 Multiline / Overflow
- 5.1 Image Sizing — Use Built-in Attributes
- 5.2 Circle Avatar — Not ClipOval + Container
- 5.3 Network Image Placeholder — FadeInImage
- 5.4 Image with Color Overlay — Use colorBlendMode
- 5.5 Icon Sizing + Color — Use Icon Attributes
- 6.1 ListView Variants
- 6.2 GridView Variants
- 6.3 Avoid Nested Scrollables — Use Slivers
- 6.4 Avoid shrinkWrap: true for Long Lists
- 6.5 Pull-to-Refresh
- 6.6 Carousel / Page View
- 7.1 InputDecoration — Use ALL Its Attributes
- 7.2 Form Validation — TextFormField + Form
- 7.3 Toggle Widgets — Use Semantic Variants
- 7.4 Segmented Toggle — SegmentedButton (M3)
- 7.5 Dropdown — DropdownMenu vs DropdownButton
- 7.6 Context Menu / Overflow Menu — MenuAnchor
- 7.7 Search — SearchBar + SearchAnchor (M3)
- 7.8 Date & Time Pickers — Use showDatePicker / showTimePicker
- 8.1 AppBar — Use All Dedicated Slots
- 8.2 SliverAppBar — For Collapsible App Bar
- 8.3 Scaffold Slots — Use All Available Slots
- 8.4 Bottom Navigation — NavigationBar (M3)
- 8.5 Side Navigation — NavigationDrawer (M3) + NavigationRail
- 8.6 Tab Navigation — TabBar + TabBarView
- 9.1 Visibility — Preserve Widget State
- 9.2 Offstage — Preload Without Displaying
- 9.3 Tab switching
- 9.4 Badge — Notification Count (M3)
- 10.1 Implicit Animations — No AnimationController Needed
- 10.2 AnimatedList / AnimatedGrid — Animated Item Insertion/Removal
- 10.3 Hero — Shared Element Transitions
- 10.4 AnimationStyle — Customize System Animations (Flutter 3.19+)
- 11.1 When Stack IS the Right Choice
- 11.2 Positioned — All Variants
- 11.3 Stack alignment vs Align vs Positioned
- 12.1 Button Hierarchy — Use the Right Button
- 12.2 Card — Use surfaceVariant and elevation
- 12.3 Chip Variants — All Four Types
- 12.4 Divider — Semantic and Themed
- 12.5 ExpansionTile — Built-in Collapse
- 12.6 SnackBar / Dialog / BottomSheet — Use ScaffoldMessenger
- 13.1 Always const — Reduces Rebuilds
