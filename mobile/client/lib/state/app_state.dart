import 'dart:math';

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
  ClientUser? user;

  /// Clé d'idempotence de la commande en cours : gardée jusqu'au succès pour qu'un nouvel essai ne crée pas de doublon.
  String? _pendingKey;

  S get s => S(locale);
  bool get signedIn => user != null;

  Future<void> signIn(String phone, String code, {String? name}) async {
    user = await repository.verifyCode(phone, code, name: name);
    notifyListeners();
    await loadOrders();
  }

  Future<void> signOut() async {
    await repository.logout();
    user = null;
    orders.clear();
    notifyListeners();
  }

  Future<void> loadOrders() async {
    try {
      final list = await repository.orders();
      orders
        ..clear()
        ..addAll(list);
      notifyListeners();
    } catch (_) {
      // hors ligne : on garde la liste connue
    }
  }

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
    _pendingKey = null;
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
    _pendingKey = null;
    if (quantity <= 0) {
      cart.remove(line);
    } else if (quantity <= line.variant.stock) {
      line.quantity = quantity;
    }
    notifyListeners();
  }

  void setAddress(DeliveryAddress value) {
    _pendingKey = null;
    address = value;
    notifyListeners();
  }

  void setMethod(PaymentMethod value) {
    _pendingKey = null;
    method = value;
    notifyListeners();
  }

  /// Relit une commande et la remplace dans « Mes commandes ».
  Future<PlacedOrder> refreshOrder(String reference) async {
    final order = await repository.refreshOrder(reference);
    final i = orders.indexWhere((o) => o.reference == reference);
    if (i >= 0) orders[i] = order;
    notifyListeners();
    return order;
  }

  Future<PlacedOrder> placeOrder() async {
    _pendingKey ??= _newKey();
    final order = await repository.placeOrder(List.of(cart), address!, method, deliveryFee, idempotencyKey: _pendingKey!);
    _pendingKey = null;
    orders.removeWhere((o) => o.reference == order.reference);
    orders.insert(0, order);
    cart.clear();
    notifyListeners();
    return order;
  }
}

String _newKey() {
  final rnd = Random.secure();
  return List.generate(32, (_) => rnd.nextInt(16).toRadixString(16)).join();
}

/// Accès à l'état depuis les widgets (sans paquet externe).
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
