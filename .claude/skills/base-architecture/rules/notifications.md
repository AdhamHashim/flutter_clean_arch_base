---
name: notifications
description: Push and local notifications with FCM and flutter_local_notifications.
---

# Notifications (FCM + flutter_local_notifications)

The base ships no notification package. Add this only when the product needs
notifications, from the latest official docs read at that time (red flag 3):
`firebase_core`, `firebase_messaging` and `flutter_local_notifications`.
`awesome_notifications` is not used.

## Architecture

```
FCM message -> background/foreground handler -> NotificationPayload.fromMap(data)
            -> flutter_local_notifications shows it -> tap
            -> parse to a sealed NotificationAction -> NotificationRouter -> Go.navigatorKey
```

Module: `lib/src/core/notifications/`

| File | Role |
|---|---|
| `notification_manager.dart` | Single entry point: initialize, permissions, token, dispose. |
| `notification_router.dart` | `sealed class NotificationAction`, its subclasses, and the router. |
| `notification_controller.dart` | FCM handlers, channels, content and buttons. |
| `models/notification_payload.dart` | Value object built from the FCM `data` map. |
| `models/notification_enums.dart` | `NotificationType` and `NotificationChannel`. |

## Bootstrap order

1. Firebase.
2. Save the router.
3. Create the channels (messaging, general, system) before any handler fires.
4. Register the FCM handlers (message, token, background).
5. Listen to taps.
6. Handle the initial message (app was terminated and opened from a notification).

Ask for permission after the UI is up, then read the token and send it to the backend.

## Sealed action: the only source of truth for taps

```dart
sealed class NotificationAction { const NotificationAction(); }
final class NavigateToChat extends NotificationAction {
  const NavigateToChat(this.chatId);
  final String chatId;
}
final class NavigateToScreen extends NotificationAction {
  const NavigateToScreen(this.route);
  final String route;
}
final class OpenUrl extends NotificationAction {
  const OpenUrl(this.url);
  final Uri url;
}
final class DismissAction extends NotificationAction { const DismissAction(); }
```

The router switches over it exhaustively: no string comparison routing, no
silent fallback.

## Adding a notification type

1. Extend `NotificationType`.
2. Tell the content builder how to render it.
3. Add action buttons if needed.
4. Add a `NotificationAction` subclass if the tap goes somewhere new.
5. Parse it from the FCM data payload (`tryParse`, unknown values map to `DismissAction`).

## Golden rules

| Rule | Reason |
|---|---|
| Every handler called from native has `@pragma('vm:entry-point')` | tree shaking removes it in release |
| The channel id used when showing equals a registered channel | otherwise nothing appears |
| Notification ids are `int` (`payload.id.hashCode` for string ids) | platform requirement |
| No `BuildContext` in static handlers; navigate with `Go.navigatorKey` | handlers run without a UI |
| Background isolate reaches the main isolate with `IsolateNameServer` | isolates share no memory |
| The server sends data messages when the app controls layout and buttons | consistent rendering |
| Handle the initial message once | avoids routing twice |
| Android 13+ and iOS ask for permission | nothing shows without it |
| Titles and bodies built by the app use `LocaleKeys` | AR/EN |

## Native setup and checks

Take every Gradle, manifest, Podfile and Xcode capability step from the current
official docs of each package. Then test foreground, background and terminated,
tap routing in each, permission denied, and both platforms on a device.
