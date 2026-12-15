import '../models.dart';

/// Accès aux données du livreur : l'API Laravel, ou la démo intégrée.
abstract class CourierRepository {
  /// Envoie le code (WhatsApp ou SMS). Renvoie le canal utilisé.
  Future<String> requestCode(String phone);

  /// Vérifie le code ; refuse un compte qui n'est pas livreur.
  Future<Courier> verifyCode(String phone, String code);

  /// Connexion par téléphone ou e-mail + mot de passe ; refuse un compte qui n'est pas livreur.
  Future<Courier> login(String login, String password);

  /// Change le mot de passe ([current] vide si le compte n'en a pas encore).
  Future<void> setPassword({String? current, required String password});

  /// Reprend la session (jeton déjà connu).
  void resume(Courier courier);

  /// [deviceToken] : le serveur arrête d'envoyer des notifications à ce téléphone.
  Future<void> logout({String? deviceToken});

  /// Enregistre le téléphone pour les notifications push (nouvelles courses).
  Future<void> registerDevice(String token);

  /// Courses en cours, ou terminées avec [history].
  Future<List<Delivery>> deliveries({bool history = false});

  /// [at] : heure réelle d'une action faite hors ligne et envoyée plus tard.
  Future<Delivery> pickUp(int id, {DateTime? at});

  /// Remise du colis : cash reçu et [code] donné par le client (null : client sans code).
  Future<Delivery> deliver(int id, int cashCollected, {DateTime? at, String? code});

  Future<Delivery> fail(int id, String reason);

  Future<CashSummary> cash();
}
