import 'package:flutter/widgets.dart';

import '../data/repository.dart';
import '../l10n.dart';
import '../models.dart';

/// État de l'app : langue, panier (multi-vendeurs), adresse, commandes, réseau.
class AppState extends ChangeNotifier {
  AppState(this.repository);

  final Repository repository;

  String locale = 'pt';
  bool offline = false;
  final List<CartLine> cart = [];
  DeliveryAddress? address;
  PaymentMethod method = PaymentMethod.cashOnDelivery;
  final List<PlacedOrder> orders = [];

  S get s => S(locale);

  void setLocale(String value) {
    locale = value;
    notifyListeners();
  }

  void toggleOffline() {
    offline = !offline;
    notifyListeners();
  }

  int get cartCount => cart.fold(0, (sum, l) => sum + l.quantity);
  int get subtotal => cart.fold(0, (sum, l) => sum + l.total);
  int get shopCount => cart.map((l) => l.product.shop.id).toSet().length;
  int get deliveryFee => deliveryFeeFor(shopCount);
  int get total => subtotal + deliveryFee;

  /// Lignes regroupées par boutique, dans l'ordre d'ajout.
  Map<Shop, List<CartLine>> get cartByShop {
    final map = <Shop, List<CartLine>>{};
    for (final line in cart) {
      map.putIfAbsent(line.product.shop, () => []).add(line);
    }
    return map;
  }

  /// Renvoie false si le stock ne permet pas d'en ajouter un de plus.
  bool add(Product product, Variant variant) {
    final existing = cart.where((l) => l.variant.id == variant.id).firstOrNull;
    if ((existing?.quantity ?? 0) + 1 > variant.stock) return false;
    if (existing != null) {
      existing.quantity++;
    } else {
      cart.add(CartLine(product: product, variant: variant, quantity: 1));
    }
    notifyListeners();
    return true;
  }

  void setQuantity(CartLine line, int quantity) {
    if (quantity <= 0) {
      cart.remove(line);
    } else if (quantity <= line.variant.stock) {
      line.quantity = quantity;
    }
    notifyListeners();
  }

  void setAddress(DeliveryAddress value) {
    address = value;
    notifyListeners();
  }

  void setMethod(PaymentMethod value) {
    method = value;
    notifyListeners();
  }

  Future<PlacedOrder> placeOrder() async {
    final order = await repository.placeOrder(List.of(cart), address!, method, deliveryFee);
    orders.insert(0, order);
    cart.clear();
    notifyListeners();
    return order;
  }
}

/// Accès à l'état depuis les widgets (sans paquet externe).
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
