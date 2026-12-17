import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;

import '../models.dart';
import 'local_store.dart';
import 'repository.dart';

/// Réseau instable et cher : le catalogue, les avis et les commandes déjà vus sont gardés sur le téléphone.
/// Sans réseau, l'app montre la dernière version connue et [offline] passe à true (bandeau « hors ligne »).
/// Les actions qui changent quelque chose (commande, connexion, avis) passent toujours par le serveur.
class OfflineRepository implements Repository {
  OfflineRepository(this.inner, this.store);

  final Repository inner;
  final LocalStore store;

  /// true : la dernière lecture a échoué faute de réseau, les données viennent du téléphone.
  final ValueNotifier<bool> offline = ValueNotifier(false);

  /// Démonstration : fait comme si le réseau était coupé.
  bool simulateOffline = false;

  static const catalogKey = 'catalog';
  static const ordersKey = 'orders_cache';
  static const _maxLists = 12; // listes de produits gardées (accueil, catégories), pour rester léger

  Map<String, dynamic> _catalog() {
    try {
      final raw = store.read(catalogKey);
      if (raw != null) return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {}
    return {};
  }

  void _saveCatalog(Map<String, dynamic> catalog) => store.write(catalogKey, jsonEncode(catalog));

  /// Lit au serveur et garde le résultat ; sans réseau, relit la copie du téléphone (null si aucune).
  Future<T> _read<T>(Future<T> Function() fetch, void Function(T) save, T? Function() cached) async {
    try {
      if (simulateOffline) throw ApiFailure('network');
      final value = await fetch();
      save(value);
      offline.value = false;
      return value;
    } on ApiFailure catch (e) {
      if (!e.isUnreachable) rethrow;
      final copy = cached();
      offline.value = true;
      if (copy == null) rethrow;
      return copy;
    }
  }

  @override
  Future<List<Category>> categories() => _read(
        inner.categories,
        (list) => _saveCatalog({..._catalog(), 'categories': [for (final c in list) categoryToJson(c)]}),
        () {
          final raw = _catalog()['categories'] as List?;
          return raw == null ? null : [for (final c in raw) categoryFromJson(Map<String, dynamic>.from(c as Map))];
        },
      );

  @override
  Future<DeliveryZones> deliveryZones() => _read(
        inner.deliveryZones,
        (zones) => _saveCatalog({..._catalog(), 'zones': zones.toJson()}),
        () {
          final raw = _catalog()['zones'] as Map?;
          return raw == null ? null : DeliveryZones.fromJson(Map<String, dynamic>.from(raw));
        },
      );

  @override
  Future<List<PromoBanner>> banners() => _read(
        inner.banners,
        (list) => _saveCatalog({..._catalog(), 'banners': [for (final b in list) bannerToJson(b)]}),
        () {
          final raw = _catalog()['banners'] as List?;
          return raw == null ? null : [for (final b in raw) bannerFromJson(Map<String, dynamic>.from(b as Map))];
        },
      );

  @override
  Future<List<Product>> bestSellers() => _read(
        inner.bestSellers,
        (list) => _saveCatalog({..._catalog(), 'best': [for (final p in list) productToJson(p)]}),
        () {
          final raw = _catalog()['best'] as List?;
          if (raw == null) return null;
          final shops = <int, Shop>{};
          return [for (final p in raw) productFromJson(Map<String, dynamic>.from(p as Map), shops)];
        },
      );

  @override
  Future<List<Product>> products({int? categoryId, String? query, String? shop, ProductFilter filter = const ProductFilter(), int page = 1}) {
    final q = query?.trim() ?? '';
    final key = 'c${categoryId ?? 0}';
    // pages suivantes : seulement avec le réseau (hors ligne, la première page montre déjà tout ce qui est connu)
    if (page > 1) {
      if (simulateOffline) return Future.error(ApiFailure('network'));
      return inner.products(categoryId: categoryId, query: query, shop: shop, filter: filter, page: page);
    }
    return _read(
      () => inner.products(categoryId: categoryId, query: query, shop: shop, filter: filter),
      (list) {
        // les recherches, boutiques et listes filtrées ne sont pas gardées : on les refait sur les listes connues
        if (q.isNotEmpty || shop != null || !filter.isDefault) return;
        final catalog = _catalog();
        final lists = Map<String, dynamic>.from(catalog['products'] as Map? ?? {})..remove(key);
        lists[key] = [for (final p in list) productToJson(p)];
        while (lists.length > _maxLists) {
          lists.remove(lists.keys.first);
        }
        _saveCatalog({...catalog, 'products': lists});
      },
      () {
        final lists = _catalog()['products'] as Map?;
        if (lists == null) return null;
        final shops = <int, Shop>{};
        final known = <int, Product>{};
        for (final list in lists.values) {
          for (final raw in list as List) {
            final p = productFromJson(Map<String, dynamic>.from(raw as Map), shops);
            known[p.id] = p;
          }
        }
        if (shop != null) {
          return filter.apply(known.values.where((p) => p.shop.slug == shop).toList());
        }
        if (q.isEmpty && lists[key] == null && categoryId != null) {
          return filter.apply(known.values.where((p) => p.categoryId == categoryId).toList());
        }
        if (q.isEmpty) {
          final own = lists[key] as List?;
          return filter.apply(own == null ? known.values.toList() : [for (final raw in own) known[(raw as Map)['id']]!]);
        }
        final words = foldText(q).split(' ').where((w) => w.isNotEmpty);
        return filter.apply(known.values
            .where((p) => categoryId == null || p.categoryId == categoryId)
            .where((p) => words.every(foldText('${p.name} ${p.description} ${p.shop.name}').contains))
            .toList());
      },
    );
  }

  @override
  Future<Shop> shop(String slug) => _read(
        () => inner.shop(slug),
        (_) {},
        () {
          for (final list in (_catalog()['products'] as Map?)?.values ?? const []) {
            for (final raw in list as List) {
              final shop = Map<String, dynamic>.from((raw as Map)['shop'] as Map);
              if (shop['slug'] == slug) return shopFromJson(shop);
            }
          }
          return null;
        },
      );

  /// Sans réseau : la dernière copie connue du produit (listes gardées), stock possiblement ancien.
  @override
  Future<Product> product(String slug) => _read(
        () => inner.product(slug),
        (_) {},
        () {
          final lists = _catalog()['products'] as Map?;
          final shops = <int, Shop>{};
          for (final list in lists?.values ?? const []) {
            for (final raw in list as List) {
              if ((raw as Map)['slug'] == slug) return productFromJson(Map<String, dynamic>.from(raw), shops);
            }
          }
          return null;
        },
      );

  @override
  Future<List<Product>> favorites() {
    if (simulateOffline) throw ApiFailure('network');
    return inner.favorites();
  }

  /// « Para si » : la dernière liste reçue reste affichée sans réseau.
  @override
  Future<List<Product>> recommendations({String? visitorId, bool personalized = true}) => _read(
        () => inner.recommendations(visitorId: visitorId, personalized: personalized),
        (list) => _saveCatalog({..._catalog(), 'for_you': [for (final p in list) productToJson(p)]}),
        () {
          final raw = _catalog()['for_you'] as List?;
          if (raw == null) return null;
          final shops = <int, Shop>{};
          return [for (final p in raw) productFromJson(Map<String, dynamic>.from(p as Map), shops)];
        },
      );

  @override
  Future<List<Product>> similar(Product product) {
    if (simulateOffline) return Future.error(ApiFailure('network'));
    return inner.similar(product);
  }

  @override
  Future<void> sendEvents(String? visitorId, List<Map<String, dynamic>> events) {
    if (simulateOffline) return Future.error(ApiFailure('network'));
    return inner.sendEvents(visitorId, events);
  }

  @override
  Future<void> forgetHistory(String? visitorId) {
    if (simulateOffline) return Future.error(ApiFailure('network'));
    return inner.forgetHistory(visitorId);
  }

  @override
  Future<void> setFavorite(int productId, bool favorite) {
    if (simulateOffline) throw ApiFailure('network');
    return inner.setFavorite(productId, favorite);
  }

  @override
  Future<List<Review>> reviews(String productSlug) => _read(
        () => inner.reviews(productSlug),
        (list) {
          final catalog = _catalog();
          _saveCatalog({
            ...catalog,
            'reviews': {...?(catalog['reviews'] as Map?), productSlug: [for (final r in list.take(10)) reviewToJson(r)]},
          });
        },
        () {
          final raw = (_catalog()['reviews'] as Map?)?[productSlug] as List?;
          return raw == null ? null : [for (final r in raw) reviewFromJson(Map<String, dynamic>.from(r as Map))];
        },
      );

  @override
  Future<List<PlacedOrder>> orders() => _read(
        inner.orders,
        (list) => store.write(ordersKey, jsonEncode([for (final o in list.take(30)) storedOrderToJson(o)])),
        () {
          try {
            final raw = store.read(ordersKey);
            return raw == null ? null : [for (final o in jsonDecode(raw) as List) storedOrderFromJson(Map<String, dynamic>.from(o as Map))];
          } catch (_) {
            return null;
          }
        },
      );

  @override
  Future<void> logout({String? deviceToken}) async {
    store.write(ordersKey, null); // les commandes sont personnelles : effacées à la déconnexion
    await inner.logout(deviceToken: deviceToken);
  }

  // --- le reste passe directement au serveur ---

  @override
  bool get isDemo => inner.isDemo;

  @override
  bool get orangeMoney => inner.orangeMoney;

  @override
  Future<String> requestCode(String phone) => inner.requestCode(phone);

  @override
  Future<ClientUser> verifyCode(String phone, String code, {String? name}) => inner.verifyCode(phone, code, name: name);

  @override
  Future<void> registerDevice(String token) => inner.registerDevice(token);

  @override
  Future<ClientUser> login(String login, String password) => inner.login(login, password);

  @override
  Future<ClientUser> register({required String name, required String phone, String? email, required String password}) =>
      inner.register(name: name, phone: phone, email: email, password: password);

  @override
  Future<void> setPassword({String? current, required String password}) => inner.setPassword(current: current, password: password);

  @override
  Future<ClientUser> updateProfile({String? name, String? email}) => inner.updateProfile(name: name, email: email);

  @override
  Future<ClientUser> setFavoriteAlerts(bool on) => inner.setFavoriteAlerts(on);

  @override
  Future<void> deleteAccount() async {
    await inner.deleteAccount();
    store.write(ordersKey, null);
  }

  @override
  String? get sessionToken => inner.sessionToken;

  @override
  void resumeSession(String token) => inner.resumeSession(token);

  @override
  Future<PlacedOrder> refreshOrder(String reference) => inner.refreshOrder(reference);

  @override
  Future<PlacedOrder> submitReview(String reference, int orderItemId, int rating, String? comment) =>
      inner.submitReview(reference, orderItemId, rating, comment);

  @override
  Future<PlacedOrder> placeOrder(List<CartLine> lines, DeliveryAddress address, PaymentMethod method, int deliveryFee, {required String idempotencyKey}) =>
      inner.placeOrder(lines, address, method, deliveryFee, idempotencyKey: idempotencyKey);
}
