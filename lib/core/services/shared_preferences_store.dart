import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

/// [KeyValueStore] that survives app restarts using platform preferences.
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  Future<void> _lastWrite = Future<void>.value();

  @override
  bool get isPersistent => true;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _enqueue(() => _preferences.setString(key, value));

  @override
  Future<void> remove(String key) => _enqueue(() => _preferences.remove(key));

  /// Runs writes one at a time so rapid changes are stored in order. A failed
  /// write is reported to its caller without blocking later ones.
  Future<void> _enqueue(Future<void> Function() write) {
    final result = _lastWrite.then((_) => write());
    _lastWrite = result.then((_) {}, onError: (_) {});
    return result;
  }
}
