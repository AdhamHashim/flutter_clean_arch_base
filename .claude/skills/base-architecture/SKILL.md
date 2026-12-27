---
name: base-architecture
description: Architecture, state and data rules: Clean Architecture, DI, API pipeline, Cubit/BLoC, errors, logging, packages, notifications. Required for any feature, endpoint, cubit, repository, form, package or notification work.
---

# base-architecture

🚨 Red flags. Read every file below that touches the task **before** writing code, and build to it. A feature that breaks one is not done.

Where an example conflicts with these, these win: `.claude/rules/red-flags.md`, `.claude/rules/state.md`, `.claude/rules/data-and-requests.md`, `.claude/rules/ui-and-data.md`, `.claude/rules/project.md`. Older examples that show a remote data source only also need the local data source and `watch...`/`AsyncCubit.load` flow from `data-and-requests.md`. Some examples use widget or token names from the old project: use the widget that exists in `lib/src/core/`.

- [`rules/di-and-architecture.md`](rules/di-and-architecture.md): Keep DI usage and high-level layering consistent in Flutter_Base.
- [`rules/api-pipeline.md`](rules/api-pipeline.md): Complete API integration pipeline from Postman → ApiEndpoints → Model + Mapper → Entity → DataSource (BaseRemoteSource.request) → Repository → UseCase → Cubit → UI. Step-by-step for GET/POST/PUT/DELETE endpoints.
- [`rules/form-api-pipeline.md`](rules/form-api-pipeline.md): Complete form-to-API pipeline — FormMixin, ViewController, Params, validation, AppButton, file upload, and success handling in Flutter_Base.
- [`rules/bloc-patterns.md`](rules/bloc-patterns.md): AsyncCubit templates, CRUD local updates, AsyncBlocBuilder, PaginatedAsyncCubit, and BlocListener patterns for Flutter_Base.
- [`rules/bloc-provider-scoping.md`](rules/bloc-provider-scoping.md): BlocProvider scoping rules — where to provide cubits, single vs multi, shared vs isolated, and common mistakes in Flutter_Base.
- [`rules/error-handling-and-resilience.md`](rules/error-handling-and-resilience.md): Unified error handling, resilience, and UX rules for API-driven features.
- [`rules/logging-and-debugging.md`](rules/logging-and-debugging.md): Safe logging and debugging practices for Flutter_Base.
- [`rules/pubspec-manager.md`](rules/pubspec-manager.md): Package detection, platform configuration, method channels, and dependency management for Flutter_Base.
- [`rules/notifications.md`](rules/notifications.md): Push and local notifications with FCM and flutter_local_notifications.
- [`rules/NETWORK_LAYER_GUIDE.md`](rules/NETWORK_LAYER_GUIDE.md): 📘 شرح تفصيلي للـ Network Layer
