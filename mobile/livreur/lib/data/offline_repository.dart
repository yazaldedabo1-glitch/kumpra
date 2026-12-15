import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;

import '../models.dart';
import 'local_store.dart';
import 'repository.dart';

/// Une action faite sans réseau, envoyée au serveur dès que possible (dans l'ordre).
class PendingAction {
  const PendingAction({required this.type, required this.deliveryId, required this.at, this.cash, this.reason, this.code});

  /// pickup, deliver ou fail.
  final String type;
  final int deliveryId;
  final DateTime at;
  final int? cash;
  final String? reason;

  /// Code de remise tapé par le livreur (vérifié par le serveur à l'envoi).
  final String? code;

  Map<String, dynamic> toJson() => {'type': type, 'id': deliveryId, 'at': at.toUtc().toIso8601String(), 'cash': cash, 'reason': reason, 'code': code};

  static PendingAction? fromJson(Object? json) {
    if (json is! Map) return null;
    final at = DateTime.tryParse(json['at'] as String? ?? '');
    final id = json['id'];
    if (at == null || id is! int) return null;
    return PendingAction(type: json['type'] as String? ?? '', deliveryId: id, at: at, cash: json['cash'] as int?, reason: json['reason'] as String?, code: json['code'] as String?);
  }
}

/// Le livreur travaille aussi là où il n'y a pas de réseau :
/// - les courses et le cash du dernier chargement restent lisibles sur le téléphone ;
/// - récupération, livraison et échec sont gardés puis envoyés au retour du réseau,
///   avec l'heure réelle de l'action ;
/// - une action refusée par le serveur (déjà faite, course retirée…) est abandonnée
///   et comptée dans [rejected] : la liste rechargée montre alors l'état réel.
class OfflineRepository implements CourierRepository {
  OfflineRepository(this.inner, this.store, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    pending.value = _outbox().length;
  }

  final CourierRepository inner;
  final LocalStore store;
  final DateTime Function() _clock;

  static const cacheKey = 'courier_cache';
  static const outboxKey = 'courier_outbox';

  /// Vrai quand le dernier appel n'a pas pu joindre le serveur.
  final ValueNotifier<bool> offline = ValueNotifier(false);

  /// Nombre d'actions pas encore envoyées.
  final ValueNotifier<int> pending = ValueNotifier(0);

  /// Actions refusées par le serveur lors du dernier envoi.
  int rejected = 0;

  /// Démo et tests : fait comme si le réseau était coupé.
  bool simulateOffline = false;

  static bool _isNetwork(Object e) => e is ApiFailure && e.message == 'network';

  Future<T> _online<T>(Future<T> Function() call) async {
    if (simulateOffline) {
      offline.value = true;
      throw ApiFailure('network');
    }
    try {
      final result = await call();
      offline.value = false;
      return result;
    } catch (e) {
      if (_isNetwork(e)) offline.value = true;
      rethrow;
    }
  }

  // ---- cache ----

  Map<String, dynamic> _cache() {
    try {
      final raw = store.read(cacheKey);
      return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveCache(Map<String, dynamic> cache) => store.write(cacheKey, jsonEncode(cache));

  List<Delivery> _cachedRows() {
    final rows = _cache()['rows'];
    if (rows is! List) return [];
    final out = <Delivery>[];
    for (final r in rows) {
      try {
        out.add(Delivery.fromJson(Map<String, dynamic>.from(r as Map)));
      } catch (_) {}
    }
    return out;
  }

  /// Garde les courses connues (en cours et historique récent, 50 au plus).
  Future<void> _remember(Iterable<Delivery> rows, {bool replaceActive = false, bool replaceHistory = false}) async {
    final cache = _cache();
    final byId = <int, Delivery>{
      for (final d in _cachedRows())
        if (!(replaceActive && d.status.active) && !(replaceHistory && !d.status.active)) d.id: d,
    };
    for (final d in rows) {
      byId[d.id] = d;
    }
    final all = byId.values.toList()..sort((a, b) => (b.assignedAt ?? DateTime(0)).compareTo(a.assignedAt ?? DateTime(0)));
    cache['rows'] = [for (final d in all.take(50)) d.toJson()];
    await _saveCache(cache);
  }

  // ---- actions en attente ----

  List<PendingAction> _outbox() {
    try {
      final raw = store.read(outboxKey);
      if (raw == null) return [];
      return [for (final a in jsonDecode(raw) as List) ?PendingAction.fromJson(a)];
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveOutbox(List<PendingAction> actions) async {
    await store.write(outboxKey, actions.isEmpty ? null : jsonEncode([for (final a in actions) a.toJson()]));
    pending.value = actions.length;
  }

  /// Applique les actions en attente aux courses venues du serveur ou du cache.
  List<Delivery> _withPending(List<Delivery> rows) {
    final actions = _outbox();
    if (actions.isEmpty) return rows;
    final byId = {for (final d in rows) d.id: d};
    for (final a in actions) {
      final d = byId[a.deliveryId] ?? _cachedRows().where((c) => c.id == a.deliveryId).firstOrNull;
      if (d != null) byId[a.deliveryId] = _applyLocally(d, a);
    }
    return byId.values.toList();
  }

  Delivery _applyLocally(Delivery d, PendingAction a) => switch (a.type) {
        'pickup' => d.copyWith(status: DeliveryStatus.pickedUp),
        'deliver' => d.copyWith(status: DeliveryStatus.delivered, cashCollected: a.cash, deliveredAt: a.at),
        _ => d.copyWith(status: DeliveryStatus.failed, failureReason: a.reason),
      };

  /// Envoie les actions en attente, dans l'ordre. S'arrête au premier problème de réseau.
  /// Renvoie le nombre d'actions envoyées.
  Future<int> flush() async {
    var actions = _outbox();
    rejected = 0;
    var sent = 0;
    while (actions.isNotEmpty) {
      final a = actions.first;
      try {
        final updated = await _online(() => switch (a.type) {
              'pickup' => inner.pickUp(a.deliveryId, at: a.at),
              'deliver' => inner.deliver(a.deliveryId, a.cash ?? 0, at: a.at, code: a.code),
              _ => inner.fail(a.deliveryId, a.reason ?? ''),
            });
        await _remember([updated]);
        sent++;
      } on ApiFailure catch (e) {
        if (_isNetwork(e) || e.status == 401 || (e.status ?? 0) >= 500) break; // on réessaiera
        rejected++; // 404, 422… : déjà faite ou plus possible ; la liste rechargée dira l'état réel
      }
      actions = actions.sublist(1);
      await _saveOutbox(actions);
    }
    return sent;
  }

  /// Une action : envoyée tout de suite si le réseau répond, sinon gardée pour plus tard.
  Future<Delivery> _act(PendingAction action, Future<Delivery> Function() call) async {
    // des actions plus anciennes attendent : celle-ci passe après elles, pour garder l'ordre
    if (_outbox().isEmpty) {
      try {
        final updated = await _online(call);
        await _remember([updated]);
        return updated;
      } on ApiFailure catch (e) {
        if (!_isNetwork(e)) rethrow;
      }
    }
    final known = _withPending(_cachedRows()).where((d) => d.id == action.deliveryId).firstOrNull;
    if (known == null) throw ApiFailure('network');
    await _saveOutbox([..._outbox(), action]);
    return _applyLocally(known, action);
  }

  // ---- CourierRepository ----

  @override
  Future<String> requestCode(String phone) => _online(() => inner.requestCode(phone));

  @override
  Future<Courier> verifyCode(String phone, String code) => _online(() => inner.verifyCode(phone, code));

  @override
  Future<Courier> login(String login, String password) => _online(() => inner.login(login, password));

  @override
  Future<void> setPassword({String? current, required String password}) => _online(() => inner.setPassword(current: current, password: password));

  @override
  void resume(Courier courier) => inner.resume(courier);

  @override
  Future<void> logout({String? deviceToken}) async {
    await store.write(cacheKey, null);
    await _saveOutbox([]);
    try {
      await _online(() => inner.logout(deviceToken: deviceToken));
    } on ApiFailure {
      // hors ligne : le téléphone oublie la session quand même
    }
  }

  @override
  Future<void> registerDevice(String token) => _online(() => inner.registerDevice(token));

  @override
  Future<List<Delivery>> deliveries({bool history = false}) async {
    try {
      final rows = await _online(() => inner.deliveries(history: history));
      await _remember(rows, replaceActive: !history, replaceHistory: history);
      return _withPending(rows).where((d) => d.status.active != history).toList();
    } on ApiFailure catch (e) {
      if (!_isNetwork(e) || _cache()['rows'] == null) rethrow;
      return _withPending(_cachedRows()).where((d) => d.status.active != history).toList();
    }
  }

  @override
  Future<CashSummary> cash() async {
    try {
      final c = await _online(inner.cash);
      final cache = _cache()..['cash'] = c.toJson();
      await _saveCache(cache);
      return _plusPendingCash(c);
    } on ApiFailure catch (e) {
      final saved = _cache()['cash'];
      if (!_isNetwork(e) || saved is! Map) rethrow;
      return _plusPendingCash(CashSummary.fromJson(Map<String, dynamic>.from(saved)));
    }
  }

  /// Le cash d'une livraison pas encore envoyée est déjà dans la poche du livreur.
  CashSummary _plusPendingCash(CashSummary c) {
    final delivered = _outbox().where((a) => a.type == 'deliver');
    return CashSummary(
      cashInHand: c.cashInHand + delivered.fold(0, (sum, a) => sum + (a.cash ?? 0)),
      deliveries: c.deliveries + delivered.length,
    );
  }

  @override
  Future<Delivery> pickUp(int id, {DateTime? at}) {
    final action = PendingAction(type: 'pickup', deliveryId: id, at: at ?? _clock());
    return _act(action, () => inner.pickUp(id, at: at));
  }

  @override
  Future<Delivery> deliver(int id, int cashCollected, {DateTime? at, String? code}) {
    final action = PendingAction(type: 'deliver', deliveryId: id, at: at ?? _clock(), cash: cashCollected, code: code);
    return _act(action, () => inner.deliver(id, cashCollected, at: at, code: code));
  }

  @override
  Future<Delivery> fail(int id, String reason) {
    final action = PendingAction(type: 'fail', deliveryId: id, at: _clock(), reason: reason);
    return _act(action, () => inner.fail(id, reason));
  }
}
