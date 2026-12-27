---
name: chat-feature
description: Build a WhatsApp-like chat in a project made from this base. Use on your own whenever a chat, messaging, conversations or inbox appears in a request or in the design/Figma ("محتاج شات", "محادثات", "رسائل"), without being asked and without waiting for a feature list.
---

# Chat feature

Start this skill on your own when the user asks for a chat **or** a design, task or
feature you are building contains one. Then build **every** requirement in
`requirements.json`, including those the design does not show, without being asked
for them one by one. A project without chat gets none of
this: no chat code, package, dependency, permission or translation key.

## Order of authority

1. What the user says for this project.
2. WhatsApp. It is the reference for every behaviour and interaction: if the
   spec is silent, ambiguous or differs, do what WhatsApp does and say so.
3. `.claude/skills/chat-feature/CHAT_FEATURE_SPEC.md`: the full detail (behaviour, timings, sizes, states,
   texts). Read all of it before writing code.
4. This base's rules (`AGENTS.md`, `.claude/rules/`). They are never
   broken to match the spec.

The design (Figma) decides the look of what it draws. What it does not draw
(states, gestures, recording, replies and so on) is still built, from the spec and
WhatsApp, with the design's tokens. If an added element makes the visual check
fail on a designed screen, keep the element and tell the user the difference.

The spec was written for another app (Resaala). Take its behaviour and layout.
Take endpoints, hub names, payloads, colours, fonts, app name and roles from the
current project.

## Steps

1. **Inputs.** Get the backend contract (Postman, Swagger or realtime docs), the
   design (Figma), and which chat types exist (who talks to whom). Never invent a
   contract. With no contract yet, build behind the channel and data-source
   interfaces with test fakes and report the API items as blocked. With no
   design, follow WhatsApp and the project's tokens.
2. **Plan.** Put every requirement id on the task list.
3. **Build.** Adapt the spec to the base:
   - One feature, `lib/src/features/chat/`, with the shared engine and each chat
     type inside it (features may not import each other).
   - `flutter_bloc`, `get_it`/`injectable`, `easy_localization`, the base's typed
     `Failure`, and the canonical widgets in `lib/src/core/widgets/`.
   - The spec's hex colours become theme tokens, its Material icons become
     assets through `AppAssets`/`IconWidget`, `setState` becomes
     Cubit/`ValueNotifier`, and no file exceeds 400 lines.
   - Voice goes in `packages/app_voice` (spec §11-12). Realtime sits behind
     `ChatRealtimeChannel`; SignalR only if the backend is SignalR. The base's
     old `packages/app_socket` and `packages/app_notifications` are in git
     history; bring back only what this backend needs.
   - If the user points you to the Resaala source, copy `chat_ui` and `app_voice`
     from it and adapt them instead of rewriting.
   - Local data: follow `.claude/rules/data-and-requests.md` (`LocalCache` and
     `cacheFirst` for history, a `ChatLocalDataSource` that only the repository
     touches, `RevalidationSignal` on resume and reconnect). Keep the unsent
     queue out of `LocalCache` (it resets at 300 keys); look at
     `OfflineQueueManager` in `core/network/offline/`.
   - Follow the tablet rules of the base.
4. **Verify.** For each requirement:
   - `test`: a passing test whose name contains the id, e.g.
     `testWidgets('[C10-01] swipe right starts a reply', ...)`. The test must
     assert that behaviour.
   - `device`: run it on a simulator or device, save a screenshot under
     `test/features/chat/evidence/`, and record it in
     `test/features/chat/chat_evidence.json`:
     `{"evidence": {"C06-01": {"screenshot": "test/features/chat/evidence/x.png", "note": "..."}}, "na": {"C16-01": "no employee role in this app"}}`
   - `na` is only for requirements whose `when` is not `core`, and only because
     the project has no such role or feature. A missing API is blocked, not `na`.
5. **Finish.** The chat is done only when all of these pass:

   ```bash
   flutter analyze
   python3 .claude/guard/guard.py check
   python3 .claude/skills/chat-feature/verify.py
   ```

   In the final reply list what is blocked, every `na` with its reason, and
   anything not verified on a device. Never call the chat complete while
   `verify.py` fails.

## WhatsApp features that need backend support

The spec does not cover these: message reactions, edit, delete for everyone,
forward a message, search inside a chat, online / last seen. Ask the user once
which of them this project wants, and whether the backend supports them.
