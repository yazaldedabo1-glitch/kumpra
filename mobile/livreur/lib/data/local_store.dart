import 'package:shared_preferences/shared_preferences.dart';

/// Petit stockage clé → texte sur le téléphone : session, langue, courses, actions en attente.
/// Le livreur reste connecté et garde ses courses même sans réseau ou si Android ferme l'app.
abstract class LocalStore {
  String? read(String key);
  Future<void> write(String key, String? value);
}

/// Stockage en mémoire : tests et préversion web.
class MemoryStore implements LocalStore {
  MemoryStore([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}

/// Stockage persistant Android (SharedPreferences).
class PrefsStore implements LocalStore {
  PrefsStore._(this._prefs);

  final SharedPreferencesWithCache _prefs;

  static Future<PrefsStore> open() async => PrefsStore._(await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {'locale', 'theme', 'session', 'courier_cache', 'courier_outbox'}),
      ));

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String? value) => value == null ? _prefs.remove(key) : _prefs.setString(key, value);
}
