import '../models.dart';

/// Source des données. [DemoRepository] tant que l'API n'est pas en ligne,
/// [ApiRepository] avec --dart-define=API_URL=https://… .
abstract class Repository {
  Future<List<Category>> categories();
  Future<List<Product>> products({int? categoryId, String? query});
  Future<PlacedOrder> placeOrder(List<CartLine> lines, DeliveryAddress address, PaymentMethod method, int deliveryFee);
}

/// Frais de livraison : 1 000 FCFA pour la première boutique, +500 par boutique supplémentaire (valeurs provisoires de l'API).
int deliveryFeeFor(int shops) => shops == 0 ? 0 : 1000 + (shops - 1) * 500;
