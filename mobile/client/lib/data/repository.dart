import '../models.dart';

/// Source des données. [DemoRepository] tant que l'API n'est pas en ligne,
/// [ApiRepository] avec --dart-define=API_URL=https://… .
abstract class Repository {
  /// Catégories principales, chacune avec ses sous-catégories.
  Future<List<Category>> categories();

  /// Bannières de l'accueil en cours (promotions), dans l'ordre choisi par l'admin.
  Future<List<PromoBanner>> banners();
  /// Nombre de produits par page des listes (« Ver mais » charge la suivante).
  static const pageSize = 20;

  /// Produits d'une catégorie, d'une recherche ou d'une boutique, triés et filtrés selon [filter].
  /// [page] commence à 1 ; une page de moins de [pageSize] produits est la dernière.
  Future<List<Product>> products({int? categoryId, String? query, String? shop, ProductFilter filter = const ProductFilter(), int page = 1});

  /// Page boutique : nom, quartier, description, note des avis, WhatsApp.
  Future<Shop> shop(String slug);

  /// Les plus vendus (tous rayons, 50 au plus) : l'accueil les regroupe par catégorie, en un seul appel.
  Future<List<Product>> bestSellers();

  /// « Para si » : suggestions selon ce que le client a vu, cherché, mis au panier, aimé et acheté
  /// ([visitorId] : identifiant anonyme du téléphone). [personalized] à false : les plus populaires.
  Future<List<Product>> recommendations({String? visitorId, bool personalized = true});

  /// Produits semblables à une fiche (appris des clients qui regardent les mêmes produits).
  Future<List<Product>> similar(Product product);

  /// Envoie un lot de gestes ({type: view|search|cart, product_id, query, at}) pour les suggestions.
  Future<void> sendEvents(String? visitorId, List<Map<String, dynamic>> events);

  /// Efface l'historique de navigation sur le serveur (suggestions personnalisées coupées).
  Future<void> forgetHistory(String? visitorId);

  /// Fiche d'un produit relue au serveur (stock à jour).
  Future<Product> product(String slug);

  /// Favoris gardés sur le compte (connecté), les derniers ajoutés d'abord, stock à jour.
  Future<List<Product>> favorites();

  /// Ajoute ou retire un favori sur le compte ; sans effet si c'est déjà fait.
  Future<void> setFavorite(int productId, bool favorite);

  /// Délais de livraison par quartier (réglés par l'admin).
  Future<DeliveryZones> deliveryZones();

  /// Données d'exemple, sans serveur.
  bool get isDemo;

  /// Orange Money n'est proposé que si le serveur l'accepte.
  bool get orangeMoney;

  /// Envoie le code de connexion ; renvoie le canal (« whatsapp » ou « sms »).
  Future<String> requestCode(String phone);

  /// Vérifie le code ; [name] sert à la création du compte.
  Future<ClientUser> verifyCode(String phone, String code, {String? name});

  /// Connexion par téléphone ou e-mail + mot de passe (sans SMS).
  Future<ClientUser> login(String login, String password);

  /// Création de compte avec mot de passe ; [phone] déjà normalisé (+245…).
  Future<ClientUser> register({required String name, required String phone, String? email, required String password});

  /// Choisit ou change le mot de passe ; [current] exigé s'il en existe déjà un.
  Future<void> setPassword({String? current, required String password});

  /// [deviceToken] : le serveur arrête d'envoyer des notifications à ce téléphone.
  Future<void> logout({String? deviceToken});

  /// Enregistre le téléphone pour les notifications push (jeton FCM).
  Future<void> registerDevice(String token);

  /// Nom et e-mail du compte (le téléphone reste l'identifiant de connexion).
  Future<ClientUser> updateProfile({String? name, String? email});

  /// Alertes de baisse de prix sur les favoris (notifications push).
  Future<ClientUser> setFavoriteAlerts(bool on);

  /// Ferme le compte : données personnelles effacées sur le serveur, session terminée.
  Future<void> deleteAccount();

  /// Jeton de session à garder sur le téléphone (null si déconnecté).
  String? get sessionToken;

  /// Reprend une session gardée sur le téléphone, sans redemander de code.
  void resumeSession(String token);

  /// Commandes du client, les plus récentes d'abord.
  Future<List<PlacedOrder>> orders();

  /// Relit une commande (statut du paiement Orange Money au retour du client).
  Future<PlacedOrder> refreshOrder(String reference);

  /// Avis publiés d'un produit, les plus récents d'abord.
  Future<List<Review>> reviews(String productSlug);

  /// Avis sur un article livré ; renvoie la commande à jour.
  Future<PlacedOrder> submitReview(String reference, int orderItemId, int rating, String? comment);

  /// [idempotencyKey] : la même clé renvoie la même commande si l'envoi est répété (réseau instable).
  Future<PlacedOrder> placeOrder(List<CartLine> lines, DeliveryAddress address, PaymentMethod method, int deliveryFee, {required String idempotencyKey});
}

/// Frais de livraison : 1 000 FCFA pour la première boutique, +500 par boutique supplémentaire (valeurs provisoires de l'API).
int deliveryFeeFor(int shops) => shops == 0 ? 0 : 1000 + (shops - 1) * 500;
