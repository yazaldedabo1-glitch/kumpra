import 'dart:async';

/// Notification reçue : [reference] est la commande concernée, [product] le slug d'un produit (baisse de prix d'un favori).
class PushMessage {
  const PushMessage({this.reference, this.product, this.body});

  final String? reference;
  final String? product;
  final String? body;
}

/// Notifications push du téléphone. Sans configuration Firebase, [NoPush] : l'app marche sans push.
abstract class PushService {
  /// Demande l'autorisation (Android 13+) et renvoie le jeton du téléphone, ou null.
  Future<String?> token();

  /// Le jeton a changé (Firebase le renouvelle parfois) : à renvoyer au serveur.
  Stream<String> get tokenRefresh;

  /// Notification reçue pendant que l'app est ouverte.
  Stream<PushMessage> get received;

  /// Le client a touché une notification pour ouvrir l'app.
  Stream<PushMessage> get opened;
}

class NoPush implements PushService {
  const NoPush();

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenRefresh => const Stream.empty();

  @override
  Stream<PushMessage> get received => const Stream.empty();

  @override
  Stream<PushMessage> get opened => const Stream.empty();
}

/// Pour les tests : on pousse les messages à la main.
class FakePush implements PushService {
  FakePush([this.value = 'fcm-test']);

  String? value;
  final _refresh = StreamController<String>.broadcast();
  final _received = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();

  void refresh(String t) => _refresh.add(value = t);
  void receive(PushMessage m) => _received.add(m);
  void open(PushMessage m) => _opened.add(m);

  @override
  Future<String?> token() async => value;

  @override
  Stream<String> get tokenRefresh => _refresh.stream;

  @override
  Stream<PushMessage> get received => _received.stream;

  @override
  Stream<PushMessage> get opened => _opened.stream;
}
