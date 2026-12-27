# 🚨 Screen state goes through `lib/src/core/state/`

Every view handles loading, data, empty, error, refresh and paging with these
classes. Never invent another way in a feature or a project. They may be
reorganised or improved to raise quality, never removed or replaced.

| Screen | Cubit | View |
| --- | --- | --- |
| One load (object or short list), or one submit | `AsyncCubit<T>` (`load` for screen reads, `execute` for one-off calls) | `AsyncBlocBuilder` |
| Paged list | `PaginatedAsyncCubit<T>` (`fetchPage`, `watchPage` for local-first) | `PaginatedListWidget` |
| Paged dropdown or lookup | `PaginatedLookupCubit` | `AppDropdown` |

- States are `AsyncState` and `PaginatedState`; do not declare feature state
  classes with their own loading or error fields.
- No `FutureBuilder` or `StreamBuilder` for screen data, and no hand-made
  spinner or error switch.
- Local-first data flows through the same classes (`data-and-requests.md`).
- A cubit for pure UI choices (selected tab, filter) may extend `Cubit` with a
  plain value; it never holds loading, data or errors.
- A missing capability is added to `core/state` with a test, for every feature.
