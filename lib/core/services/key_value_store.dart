import 'dart:convert';

/// Minimal string storage contract for on-device user data.
///
/// `main()` installs the persistent `SharedPreferencesStore`; the in-memory
/// implementation remains the default for tests and previews.
abstract interface class KeyValueStore {
  /// Whether values outlive the current app process.
  bool get isPersistent;

  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

/// JSON convenience helpers shared by repositories built on [KeyValueStore].
extension KeyValueStoreJson on KeyValueStore {
  /// Reads a JSON object, returning `null` when it is missing or malformed.
  Future<Map<String, Object?>?> readJson(String key) async {
    final raw = await read(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> writeJson(String key, Map<String, Object?> value) =>
      write(key, jsonEncode(value));
}
