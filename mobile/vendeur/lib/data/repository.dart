import '../models.dart';

/// Accès aux données du vendeur : l'API Laravel, ou la démo intégrée.
abstract class SellerRepository {
  /// Envoie le code (WhatsApp ou SMS). Renvoie le canal utilisé.
  Future<String> requestCode(String phone);

  Future<Seller> verifyCode(String phone, String code);

  /// Connexion par téléphone ou e-mail + mot de passe.
  Future<Seller> login(String login, String password);

  /// Création du compte (nom, téléphone, e-mail facultatif, mot de passe).
  Future<Seller> register({required String name, required String phone, String? email, required String password});

  /// Contrat lisible avant la création du compte.
  Future<ContractInfo> publicContract();

  void resume(Seller seller);

  Future<void> logout({String? deviceToken});

  /// Téléphone enregistré pour les notifications push (nouvelles commandes).
  Future<void> registerDevice(String token);

  /// Sa boutique, ou null s'il n'en a pas encore.
  Future<Shop?> shop();

  /// Demande d'ouverture (statut « pending »).
  Future<Shop> createShop({required String name, required String neighborhood, String? whatsapp, String? description});

  Future<Shop> updateShop({required String name, required String neighborhood, String? whatsapp, String? description});

  /// Dossier d'identité : un champ ou un fichier à la fois (réseau lent).
  Future<Identity> sendIdentity({String? documentType, String? documentNumber, PickedFile? front, PickedFile? back, PickedFile? selfie});

  Future<ContractInfo> contract();

  Future<Agreement> acceptContract({required String version, required String locale, required String signerName});

  /// Lien temporaire vers la copie PDF du contrat accepté (null en démo).
  Future<String?> contractCopyLink();

  /// Commandes : à traiter seulement ([toHandle]) ou toutes.
  Future<List<SellerOrder>> orders({bool toHandle = false});

  Future<void> confirmOrder(String reference);

  Future<void> markReady(String reference);

  Future<List<Product>> products();

  Future<List<Category>> categories();

  Future<Product> saveProduct({int? id, required String name, required int categoryId, String? description, required List<Variant> variants});

  Future<Product> addImage(int productId, PickedFile image);

  Future<Product> deleteImage(int productId, int imageId);

  Future<Earnings> earnings();
}
