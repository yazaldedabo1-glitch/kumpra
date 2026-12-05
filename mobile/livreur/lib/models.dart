/// Modèles de l'app livreur, calqués sur DeliveryResource (/api/v1/courier/*).
library;

enum DeliveryStatus {
  pending,
  assigned,
  pickedUp,
  delivered,
  failed;

  static DeliveryStatus parse(String? value) => switch (value) {
        'assigned' => assigned,
        'picked_up' => pickedUp,
        'delivered' => delivered,
        'failed' => failed,
        _ => pending,
      };

  bool get active => this == assigned || this == pickedUp;
}

class PickupItem {
  const PickupItem({required this.name, required this.attributes, required this.quantity});

  final String name;
  final String attributes;
  final int quantity;

  factory PickupItem.fromJson(Map<String, dynamic> json) {
    final attrs = json['variant_attributes'];
    return PickupItem(
      name: json['product_name'] as String? ?? '',
      attributes: attrs is Map ? attrs.values.join(' · ') : '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Une boutique où le livreur récupère des articles.
class Pickup {
  const Pickup({required this.shop, required this.phone, required this.neighborhood, required this.items});

  final String shop;
  final String? phone;
  final String? neighborhood;
  final List<PickupItem> items;

  factory Pickup.fromJson(Map<String, dynamic> json) => Pickup(
        shop: json['shop'] as String? ?? '',
        phone: json['phone'] as String?,
        neighborhood: json['neighborhood'] as String?,
        items: [for (final i in (json['items'] as List? ?? const [])) PickupItem.fromJson(Map<String, dynamic>.from(i as Map))],
      );
}

class Delivery {
  const Delivery({
    required this.id,
    required this.status,
    required this.reference,
    required this.cashToCollect,
    this.cashCollected,
    this.cashReconciled = false,
    this.customerName,
    required this.customerPhone,
    required this.neighborhood,
    required this.landmark,
    required this.latitude,
    required this.longitude,
    required this.mapsUrl,
    required this.pickups,
    this.notes,
    this.failureReason,
    this.assignedAt,
    this.deliveredAt,
  });

  final int id;
  final DeliveryStatus status;
  final String reference;
  final int cashToCollect;
  final int? cashCollected;
  final bool cashReconciled;
  final String? customerName;
  final String customerPhone;
  final String neighborhood;
  final String landmark;
  final double latitude;
  final double longitude;
  final String mapsUrl;
  final List<Pickup> pickups;
  final String? notes;
  final String? failureReason;
  final DateTime? assignedAt;
  final DateTime? deliveredAt;

  int get itemCount => pickups.fold(0, (sum, p) => sum + p.items.fold(0, (s, i) => s + i.quantity));

  factory Delivery.fromJson(Map<String, dynamic> json) {
    final customer = Map<String, dynamic>.from(json['customer'] as Map? ?? const {});
    final destination = Map<String, dynamic>.from(json['destination'] as Map? ?? const {});
    return Delivery(
      id: (json['id'] as num).toInt(),
      status: DeliveryStatus.parse(json['status'] as String?),
      reference: json['order_reference'] as String? ?? '',
      cashToCollect: (json['cash_to_collect'] as num?)?.toInt() ?? 0,
      cashCollected: (json['cash_collected'] as num?)?.toInt(),
      cashReconciled: json['cash_reconciled_at'] != null,
      customerName: customer['name'] as String?,
      customerPhone: customer['phone'] as String? ?? '',
      neighborhood: destination['neighborhood'] as String? ?? '',
      landmark: destination['landmark'] as String? ?? '',
      latitude: (destination['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (destination['longitude'] as num?)?.toDouble() ?? 0,
      mapsUrl: destination['maps_url'] as String? ?? '',
      pickups: [for (final p in (json['pickups'] as List? ?? const [])) Pickup.fromJson(Map<String, dynamic>.from(p as Map))],
      notes: json['notes'] as String?,
      failureReason: json['failure_reason'] as String?,
      assignedAt: DateTime.tryParse(json['assigned_at'] as String? ?? ''),
      deliveredAt: DateTime.tryParse(json['delivered_at'] as String? ?? ''),
    );
  }
}

/// Cash encaissé pas encore remis à Kumpra (GET /courier/cash).
class CashSummary {
  const CashSummary({required this.cashInHand, required this.deliveries});

  final int cashInHand;
  final int deliveries;

  factory CashSummary.fromJson(Map<String, dynamic> json) =>
      CashSummary(cashInHand: (json['cash_in_hand'] as num?)?.toInt() ?? 0, deliveries: (json['deliveries'] as num?)?.toInt() ?? 0);
}

class Courier {
  const Courier({required this.name, required this.phone, required this.token});

  final String name;
  final String phone;
  final String token;
}

/// Erreur lisible renvoyée par l'API (première erreur de validation, ou message).
class ApiFailure implements Exception {
  ApiFailure(this.message, {this.status});

  final String message;
  final int? status;

  @override
  String toString() => message;
}

/// « 955 000 201 », « +245955000201 » → « +245955000201 » ; null si invalide (même règle que le backend).
String? normalizePhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.length == 9) digits = '245$digits';
  return RegExp(r'^2459\d{8}$').hasMatch(digits) ? '+$digits' : null;
}
