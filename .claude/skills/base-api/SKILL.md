---
name: base-api
description: Backend API contract: response envelope, status codes, pagination, uploads, Postman collection. Required when designing, documenting or consuming an endpoint.
---

# base-api

🚨 Red flags. Read every file below that touches the task **before** writing code, and build to it. A feature that breaks one is not done.

Where an example conflicts with these, these win: `.claude/rules/red-flags.md`, `.claude/rules/state.md`, `.claude/rules/data-and-requests.md`, `.claude/rules/ui-and-data.md`, `.claude/rules/project.md`. Older examples that show a remote data source only also need the local data source and `watch...`/`AsyncCubit.load` flow from `data-and-requests.md`. Some examples use widget or token names from the old project: use the widget that exists in `lib/src/core/`.

- [`rules/api-design.md`](rules/api-design.md): Auto-generate API contracts (Postman Collection JSON) from Figma screens — unified entities, pagination, multi-step forms, file upload.
- [`rules/api-create-postman.md`](rules/api-create-postman.md): Entry-point prompt for generating Postman Collection + API services from existing Flutter screens. Sets inputs, gates on the question of "do you have a v2.1 collection from the backend?", then delegates the full workflow to the `api-design` + `api-pipeline` skills.
