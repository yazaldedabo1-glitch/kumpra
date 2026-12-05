import '../models.dart';

/// Accès aux données du livreur : l'API Laravel, ou la démo intégrée.
abstract class CourierRepository {
  /// Envoie le code (WhatsApp ou SMS). Renvoie le canal utilisé.
  Future<String> requestCode(String phone);

  /// Vérifie le code ; refuse un compte qui n'est pas livreur.
  Future<Courier> verifyCode(String phone, String code);

  /// Reprend la session (jeton déjà connu).
  void resume(Courier courier);

  Future<void> logout();

  /// Courses en cours, ou terminées avec [history].
  Future<List<Delivery>> deliveries({bool history = false});

  Future<Delivery> pickUp(int id);

  Future<Delivery> deliver(int id, int cashCollected);

  Future<Delivery> fail(int id, String reason);

  Future<CashSummary> cash();
}
