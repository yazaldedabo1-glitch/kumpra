import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_service.dart';

/// Push par Firebase Cloud Messaging. Firebase ne sert que de canal d'envoi : aucune donnée n'y est gardée.
class FirebasePush implements PushService {
  FirebasePush._(this._messaging);

  final FirebaseMessaging _messaging;
  final _opened = StreamController<PushMessage>.broadcast();

  /// Démarre Firebase avec [options] ; renvoie [NoPush] si ce n'est pas possible (pas de Google Play…).
  static Future<PushService> start(FirebaseOptions? options) async {
    if (options == null) return const NoPush();
    try {
      await Firebase.initializeApp(options: options);
      final push = FirebasePush._(FirebaseMessaging.instance);
      FirebaseMessaging.onMessageOpenedApp.listen((m) => push._opened.add(_message(m)));
      // app lancée en touchant la notification
      final initial = await push._messaging.getInitialMessage();
      if (initial != null) scheduleMicrotask(() => push._opened.add(_message(initial)));
      return push;
    } catch (_) {
      return const NoPush();
    }
  }

  static PushMessage _message(RemoteMessage m) => PushMessage(reference: m.data['reference'] as String?, product: m.data['product'] as String?, body: m.notification?.body);

  @override
  Future<String?> token() async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return null;
      // jeton FCM classique (accepté par l'API HTTP v1 du serveur) ; la nouvelle API « FID » n'est pas encore utilisée
      // ignore: deprecated_member_use
      return await _messaging.getToken();
    } catch (_) {
      return null; // hors ligne : on réessaiera au prochain démarrage
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get received => FirebaseMessaging.onMessage.map(_message);

  @override
  Stream<PushMessage> get opened => _opened.stream;
}
