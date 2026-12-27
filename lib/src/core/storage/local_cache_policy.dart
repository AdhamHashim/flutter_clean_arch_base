/// How long a locally stored answer is trusted before the server is asked
/// again. Pull-to-refresh always asks; this only limits automatic requests
/// (opening a screen, returning to the app, reconnecting).
abstract final class LocalCachePolicy {
  static const Duration staleAfter = Duration(minutes: 5);
}
