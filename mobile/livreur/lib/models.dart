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

  /// Valeur de l'API (« picked_up »…).
  String get api => this == pickedUp ? 'picked_up' : name;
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
    this.codeConfirmed,
  });

  /// Preuve de remise : true code du client juste, false code faux, null livrée sans code (ou pas encore).
  final bool? codeConfirmed;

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

  /// Copie modifiée (action faite hors ligne, en attente d'envoi).
  Delivery copyWith({DeliveryStatus? status, int? cashCollected, String? failureReason, DateTime? deliveredAt}) => Delivery(
        id: id,
        status: status ?? this.status,
        reference: reference,
        cashToCollect: cashToCollect,
        cashCollected: cashCollected ?? this.cashCollected,
        cashReconciled: cashReconciled,
        customerName: customerName,
        customerPhone: customerPhone,
        neighborhood: neighborhood,
        landmark: landmark,
        latitude: latitude,
        longitude: longitude,
        mapsUrl: mapsUrl,
        pickups: pickups,
        notes: notes,
        failureReason: failureReason ?? this.failureReason,
        assignedAt: assignedAt,
        deliveredAt: deliveredAt ?? this.deliveredAt,
        codeConfirmed: codeConfirmed,
      );

  /// Même forme que DeliveryResource : relu par [Delivery.fromJson] (cache du téléphone).
  Map<String, dynamic> toJson() => {
        'id': id,
        'status': status.api,
        'order_reference': reference,
        'cash_to_collect': cashToCollect,
        'cash_collected': cashCollected,
        'cash_reconciled_at': cashReconciled ? '1970-01-01T00:00:00Z' : null,
        'customer': {'name': customerName, 'phone': customerPhone},
        'destination': {'neighborhood': neighborhood, 'landmark': landmark, 'latitude': latitude, 'longitude': longitude, 'maps_url': mapsUrl},
        'pickups': [
          for (final p in pickups)
            {
              'shop': p.shop,
              'phone': p.phone,
              'neighborhood': p.neighborhood,
              'items': [
                for (final i in p.items) {'product_name': i.name, 'variant_attributes': i.attributes.isEmpty ? null : {'v': i.attributes}, 'quantity': i.quantity},
              ],
            },
        ],
        'notes': notes,
        'failure_reason': failureReason,
        'assigned_at': assignedAt?.toIso8601String(),
        'delivered_at': deliveredAt?.toIso8601String(),
        'code_confirmed': codeConfirmed,
      };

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
      codeConfirmed: json['code_confirmed'] as bool?,
    );
  }
}

/// Cash encaissé pas encore remis à Kumpra et bilan du jour (GET /courier/cash).
class CashSummary {
  const CashSummary({required this.cashInHand, required this.deliveries, this.todayDelivered = 0, this.todayFailed = 0, this.todayCash = 0});

  /// Argent à rendre à Kumpra (toutes les livraisons pas encore rapprochées).
  final int cashInHand;
  final int deliveries;

  /// Bilan d'aujourd'hui : courses livrées, échouées, argent encaissé.
  final int todayDelivered;
  final int todayFailed;
  final int todayCash;

  factory CashSummary.fromJson(Map<String, dynamic> json) {
    final today = Map<String, dynamic>.from(json['today'] as Map? ?? const {});
    int n(Object? v) => (v as num?)?.toInt() ?? 0;
    return CashSummary(
      cashInHand: n(json['cash_in_hand']),
      deliveries: n(json['deliveries']),
      todayDelivered: n(today['delivered']),
      todayFailed: n(today['failed']),
      todayCash: n(today['cash_collected']),
    );
  }

  Map<String, dynamic> toJson() => {
        'cash_in_hand': cashInHand,
        'deliveries': deliveries,
        'today': {'delivered': todayDelivered, 'failed': todayFailed, 'cash_collected': todayCash},
      };

  /// Après une action faite hors ligne (pas encore envoyée).
  CashSummary afterOffline(Delivery d) => switch (d.status) {
        DeliveryStatus.delivered => CashSummary(
            cashInHand: cashInHand + (d.cashCollected ?? 0),
            deliveries: deliveries + 1,
            todayDelivered: todayDelivered + 1,
            todayFailed: todayFailed,
            todayCash: todayCash + (d.cashCollected ?? 0)),
        DeliveryStatus.failed =>
          CashSummary(cashInHand: cashInHand, deliveries: deliveries, todayDelivered: todayDelivered, todayFailed: todayFailed + 1, todayCash: todayCash),
        _ => this,
      };
}

/// Itinéraire Google Maps passant par toutes les courses en cours, en un seul lien.
/// Ordre : celles dont les articles sont déjà récupérés d'abord, puis la plus proche à chaque fois.
/// Google Maps accepte au plus 9 étapes intermédiaires : on garde les 10 premiers arrêts.
String? routeUrl(List<Delivery> deliveries) {
  final stops = [for (final d in deliveries) if (d.status.active && (d.latitude != 0 || d.longitude != 0)) d];
  if (stops.isEmpty) return null;
  int rank(Delivery d) => d.status == DeliveryStatus.pickedUp ? 0 : 1;
  stops.sort((a, b) => rank(a).compareTo(rank(b)));
  final ordered = <Delivery>[stops.removeAt(0)];
  while (stops.isNotEmpty && ordered.length < 10) {
    final last = ordered.last;
    double dist(Delivery d) => (d.latitude - last.latitude) * (d.latitude - last.latitude) + (d.longitude - last.longitude) * (d.longitude - last.longitude);
    stops.sort((a, b) => dist(a).compareTo(dist(b)));
    ordered.add(stops.removeAt(0));
  }
  String point(Delivery d) => '${d.latitude},${d.longitude}';
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': point(ordered.last),
    if (ordered.length > 1) 'waypoints': ordered.sublist(0, ordered.length - 1).map(point).join('|'),
    'travelmode': 'driving',
  }).toString();
}

class Courier {
  const Courier({required this.name, required this.phone, required this.token});

  final String name;
  final String phone;
  final String token;

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone, 'token': token};

  static Courier? fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    if (token is! String || token.isEmpty) return null;
    return Courier(name: json['name'] as String? ?? '', phone: json['phone'] as String? ?? '', token: token);
  }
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
