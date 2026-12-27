---
name: calls-feature
description: Build audio and video calls (Zego or Agora) in a project made from this base. Use whenever the user mentions calls or a design shows one ("مكالمات", "مكالمة صوت", "مكالمة فيديو", call button, incoming call or in-call screen), without waiting to be asked or for features to be listed.
---

# Calls feature

Build **every** requirement in `requirements.json` without being asked for them
one by one, then test it. A project without calls gets none of this: no call
code, SDK, permission, background mode or translation key.

## Order of authority

1. What the user says for this project.
2. The platform's **latest official docs**, read now, at the time of the work:
   the provider (Zego or Agora), Apple, Google/Android. They decide every API,
   package version, permission and store rule. Do not build from memory, from an
   older project or from API names in the file below.
3. `.claude/skills/calls-feature/IOS_PIP_APPLE_ZEGO.md`: the idea of how the user wants calls
   to behave, mainly Picture in Picture. It was written for another app
   (Tawazon) on Zego: its app name, SDK version, missing `voip` mode, counselling
   sessions and review notes are that app's. Where the docs now differ, follow
   the docs and say so.
4. This base's rules (`AGENTS.md`, `.claude/rules/`). Never broken.

Where all of these are silent, do what a WhatsApp call does and say so.

## Steps

1. **Inputs.** Provider (Zego or Agora; ask if neither the user nor the project
   says), voice and/or video, one-to-one or group, whether the other side must
   ring (incoming calls) or both join a scheduled session, the backend contract
   (token, call signalling, push) and the design. Never invent a contract. With
   none, build behind the interfaces with fakes and report those items blocked.
2. **Docs.** Before writing code, read the provider's current quickstart, token,
   Picture in Picture, background and release-notes pages, and Apple's and
   Android's pages for what the project needs. Record each in
   `test/features/calls/calls_evidence.json` under `docs`. Start here, and search
   if a page moved:
   - Zego: <https://www.zegocloud.com/docs> and
     <https://pub.dev/packages/zego_express_engine>
   - Agora: <https://docs.agora.io> and
     <https://pub.dev/packages/agora_rtc_engine>
   - Incoming calls: <https://developer.apple.com/documentation/callkit>,
     <https://developer.apple.com/documentation/pushkit>,
     <https://developer.android.com/develop/connectivity/telecom>
3. **Plan.** Put every requirement id on the task list.
4. **Build.** One feature, `lib/src/features/calls/`. The provider SDK stays in
   its `data/` layer behind a call engine interface in `domain/`, so tests use a
   fake and the provider can change. Use the base's Cubits, `get_it`/`injectable`,
   typed `Failure`, `easy_localization`, theme tokens and shared widgets.
5. **Verify.** For each requirement:
   - `test`: a passing test whose name contains the id, e.g.
     `test('[K04-03] the timer starts when the other side joins', ...)`. The test
     must assert that behaviour.
   - `device`: screenshot from a simulator, emulator or device.
   - `real`: screenshot from a **physical** device (camera, audio, Picture in
     Picture, background and ringing are not proven on a simulator).
   - Screenshots go under `test/features/calls/evidence/`, and the record is:
     `{"docs": [{"url": "https://...", "read": "2027-01-05"}],
       "evidence": {"K09-01": {"screenshot": "test/features/calls/evidence/x.png",
       "device": "iPhone 13, iOS 18.2", "note": "..."}},
       "na": {"K11-01": "one-to-one only"}}`
   - `na` is only for requirements whose `when` is not `core`, and only because
     the project has no such feature. Missing credentials, API or device means
     blocked, not `na`.
6. **Finish.** Done only when all of these pass:

   ```bash
   flutter analyze
   python3 .claude/guard/guard.py check
   python3 .claude/skills/calls-feature/verify.py
   ```

   The final reply lists what is blocked, every `na` with its reason, what was
   not tried on a real device, and any store or provider request the user has to
   send. Never call the calls complete while `verify.py` fails.
