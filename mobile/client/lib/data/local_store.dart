import 'package:shared_preferences/shared_preferences.dart';

/// Petit stockage clé → texte sur le téléphone : panier, adresse, langue, session.
/// Le client garde son panier même si Android ferme l'app (bouton Retour, mémoire faible).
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

  /// Clés autorisées : toute nouvelle clé lue ou écrite doit être ajoutée ici,
  /// sinon l'app plante au démarrage (vérifié par test/prefs_keys_test.dart).
  static const keys = {'locale', 'cart', 'address', 'session', 'demo_orders', 'catalog', 'orders_cache', 'favorites', 'recent', 'last_search', 'theme', 'visitor_id', 'personalized', 'events_queue'};

  static Future<PrefsStore> open() async => PrefsStore._(await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(allowList: keys),
      ));

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String? value) => value == null ? _prefs.remove(key) : _prefs.setString(key, value);
}
