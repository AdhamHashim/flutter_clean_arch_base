import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../../config/language/languages.dart';
import '../shared/helpers/cache_service.dart';
import 'cached.dart';
import 'local_cache.dart';

/// [LocalCache] in an AES-encrypted Hive box; the key lives in [SecureStorage].
/// The box opens on first use, so it never delays startup.
final class HiveLocalCache implements LocalCache {
  HiveLocalCache._();

  static final HiveLocalCache instance = HiveLocalCache._();

  static const String _boxName = 'local_cache';
  static const String _cipherKeyName = 'local_cache_key';
  static const int _maxEntries = 300;
  static const Duration _openTimeout = Duration(seconds: 6);

  Future<Box<String>?>? _box;
  int _revision = 0;

  @override
  int get revision => _revision;

  @override
  Future<Cached<Object?>?> read(String key) async {
    try {
      final raw = (await _open())?.get(_scoped(key));
      return raw == null ? null : _decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, Object? json) async {
    try {
      final box = await _open();
      if (box == null) return;
      // Search results and detail pages add keys without limit; the cache is
      // disposable, so starting over is enough.
      if (box.length >= _maxEntries) await box.clear();
      await box.put(_scoped(key), _encode(json, DateTime.now()));
    } catch (_) {
      // Storing is best effort.
    }
  }

  @override
  Future<void> update(String key, Object? Function(Object? json) change) async {
    _revision++;
    try {
      final box = await _open();
      if (box == null) return;
      for (final entry in _entriesOf(box, key)) {
        final cached = _decode(box.get(entry)!);
        await box.put(entry, _encode(change(cached.data), cached.savedAt));
      }
    } catch (_) {
      await clear();
    }
  }

  @override
  Future<void> remove(String key) async {
    _revision++;
    try {
      final box = await _open();
      if (box == null) return;
      await box.deleteAll(_entriesOf(box, key));
    } catch (_) {
      await clear();
    }
  }

  @override
  Future<void> clear() async {
    _revision++;
    try {
      final box = await _open();
      if (box != null) {
        await box.clear();
        return;
      }
      // The box cannot be opened now. Without its key the old records can never
      // be read by the next account.
      await SecureStorage.delete(_cipherKeyName);
    } catch (_) {
      // Nothing readable is left behind to clean.
    }
  }

  Future<Box<String>?> _open() => _box ??= _openBox()
      .timeout(_openTimeout)
      .then<Box<String>?>(
        (box) => box,
        onError: (Object _) {
          _box = null;
          return null;
        },
      );

  Future<Box<String>> _openBox() async {
    await Hive.initFlutter();
    var encodedKey = await SecureStorage.read(_cipherKeyName);
    if (encodedKey == null) {
      encodedKey = base64Encode(Hive.generateSecureKey());
      await SecureStorage.write(_cipherKeyName, encodedKey);
    }
    final cipher = HiveAesCipher(base64Decode(encodedKey));
    try {
      return await Hive.openBox<String>(_boxName, encryptionCipher: cipher);
    } catch (_) {
      await Hive.deleteBoxFromDisk(_boxName);
      return Hive.openBox<String>(_boxName, encryptionCipher: cipher);
    }
  }

  static String _scoped(String key) {
    var language = '';
    try {
      language = Languages.currentLanguage.languageCode;
    } catch (_) {
      // No navigator yet.
    }
    return '$language|$key';
  }

  static List<dynamic> _entriesOf(Box<String> box, String key) =>
      box.keys.where((entry) => entry.toString().endsWith('|$key')).toList();

  static String _encode(Object? json, DateTime savedAt) =>
      '${savedAt.millisecondsSinceEpoch}\n${jsonEncode(json)}';

  static Cached<Object?> _decode(String raw) {
    final split = raw.indexOf('\n');
    return Cached<Object?>(
      jsonDecode(raw.substring(split + 1)),
      DateTime.fromMillisecondsSinceEpoch(int.parse(raw.substring(0, split))),
    );
  }
}
