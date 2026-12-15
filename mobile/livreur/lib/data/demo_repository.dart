import '../models.dart';
import 'repository.dart';

/// Démo sans serveur : trois courses à Bissau, code 123456 pour tous.
/// Les données suivent exactement le JSON de l'API pour tester aussi l'analyse.
class DemoRepository implements CourierRepository {
  DemoRepository({this.latency = const Duration(milliseconds: 250)}) {
    _rows = [for (final json in _seed()) Delivery.fromJson(json)];
  }

  static const demoPhone = '955 000 201';
  static const demoCode = '123456';
  static const demoPassword = 'kumpra123';
  String _password = demoPassword;

  final Duration latency;
  late List<Delivery> _rows;

  Future<void> _wait() => Future.delayed(latency);

  @override
  Future<String> requestCode(String phone) async {
    await _wait();
    if (normalizePhone(phone) == null) throw ApiFailure('invalid_phone');
    return 'whatsapp';
  }

  @override
  Future<Courier> verifyCode(String phone, String code) async {
    await _wait();
    if (code != demoCode) throw ApiFailure('invalid_code');
    return Courier(name: 'Braima Djaló', phone: normalizePhone(phone) ?? phone, token: 'demo');
  }

  @override
  Future<Courier> login(String login, String password) async {
    await _wait();
    if (password != _password) throw ApiFailure('login_failed');
    return Courier(name: 'Braima Djaló', phone: normalizePhone(login) ?? '+245955000201', token: 'demo');
  }

  @override
  Future<void> setPassword({String? current, required String password}) async {
    await _wait();
    if (current != _password) throw ApiFailure('password_wrong');
    _password = password;
  }

  @override
  void resume(Courier courier) {}

  /// Démo : téléphones « enregistrés » (pas de serveur).
  final List<String> devices = [];

  @override
  Future<void> logout({String? deviceToken}) async {
    if (deviceToken != null) devices.remove(deviceToken);
  }

  @override
  Future<void> registerDevice(String token) async => devices.add(token);

  @override
  Future<List<Delivery>> deliveries({bool history = false}) async {
    await _wait();
    return _rows.where((d) => d.status.active != history).toList();
  }

  Delivery _replace(int id, Delivery Function(Delivery d) change) {
    final i = _rows.indexWhere((d) => d.id == id);
    if (i < 0) throw ApiFailure('not_found', status: 404);
    return _rows[i] = change(_rows[i]);
  }

  Delivery _with(Delivery d, {required DeliveryStatus status, int? cash, String? reason, bool? codeConfirmed}) => Delivery(
        id: d.id,
        status: status,
        reference: d.reference,
        cashToCollect: d.cashToCollect,
        cashCollected: cash ?? d.cashCollected,
        customerName: d.customerName,
        customerPhone: d.customerPhone,
        neighborhood: d.neighborhood,
        landmark: d.landmark,
        latitude: d.latitude,
        longitude: d.longitude,
        mapsUrl: d.mapsUrl,
        pickups: d.pickups,
        notes: d.notes,
        failureReason: reason ?? d.failureReason,
        assignedAt: d.assignedAt,
        deliveredAt: status == DeliveryStatus.delivered ? DateTime.now() : d.deliveredAt,
        codeConfirmed: codeConfirmed ?? d.codeConfirmed,
      );

  void _ensure(Delivery d, DeliveryStatus expected) {
    if (d.status != expected) throw ApiFailure('invalid_transition', status: 422);
  }

  @override
  Future<Delivery> pickUp(int id, {DateTime? at}) async {
    await _wait();
    return _replace(id, (d) {
      _ensure(d, DeliveryStatus.assigned);
      return _with(d, status: DeliveryStatus.pickedUp);
    });
  }

  /// Code donné par les clients de démonstration.
  static const demoDeliveryCode = '1234';

  @override
  Future<Delivery> deliver(int id, int cashCollected, {DateTime? at, String? code}) async {
    await _wait();
    return _replace(id, (d) {
      _ensure(d, DeliveryStatus.pickedUp);
      return _with(d, status: DeliveryStatus.delivered, cash: cashCollected, codeConfirmed: code == null ? null : code == demoDeliveryCode);
    });
  }

  @override
  Future<Delivery> fail(int id, String reason) async {
    await _wait();
    return _replace(id, (d) {
      if (!d.status.active) throw ApiFailure('invalid_transition', status: 422);
      return _with(d, status: DeliveryStatus.failed, reason: reason);
    });
  }

  @override
  Future<CashSummary> cash() async {
    await _wait();
    final held = _rows.where((d) => d.status == DeliveryStatus.delivered && !d.cashReconciled);
    final now = DateTime.now();
    bool today(DateTime? t) => t != null && t.toLocal().year == now.year && t.toLocal().month == now.month && t.toLocal().day == now.day;
    final done = _rows.where((d) => d.status == DeliveryStatus.delivered && today(d.deliveredAt));
    return CashSummary(
      cashInHand: held.fold(0, (s, d) => s + (d.cashCollected ?? 0)),
      deliveries: held.length,
      todayDelivered: done.length,
      todayFailed: _rows.where((d) => d.status == DeliveryStatus.failed).length,
      todayCash: done.fold(0, (s, d) => s + (d.cashCollected ?? 0)),
    );
  }

  static Map<String, dynamic> _delivery(int id, String status, String ref, int cash, String customer, String phone, String hood, String landmark,
      double lat, double lng, List<Map<String, dynamic>> pickups,
      {String? notes, int? collected, String? reconciled, String? assigned}) {
    return {
      'id': id,
      'status': status,
      'order_reference': ref,
      'cash_to_collect': cash,
      'cash_collected': collected,
      'cash_reconciled_at': reconciled,
      'currency': 'XOF',
      'customer': {'name': customer, 'phone': phone},
      'destination': {
        'neighborhood': hood,
        'landmark': landmark,
        'latitude': lat,
        'longitude': lng,
        'maps_url': 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
      },
      'pickups': pickups,
      'notes': notes,
      'failure_reason': null,
      'assigned_at': assigned ?? '2026-12-05T08:30:00Z',
      'picked_up_at': null,
      'delivered_at': status == 'delivered' ? '2026-12-04T16:10:00Z' : null,
    };
  }

  static Map<String, dynamic> _pickup(String shop, String phone, String hood, List<(String, Map<String, String>?, int)> items) => {
        'shop': shop,
        'phone': phone,
        'neighborhood': hood,
        'items': [
          for (final (name, attrs, qty) in items) {'product_name': name, 'variant_attributes': attrs, 'quantity': qty, 'status': 'ready'},
        ],
      };

  static List<Map<String, dynamic>> _seed() => [
        _delivery(1, 'assigned', 'KMP-24F7Q2', 97500, 'Aissatu Baldé', '+245955123456', 'Bairro de Ajuda', 'Perto da mesquita, portão azul',
            11.8689, -15.6206, [
          _pickup('Loja Djassi', '+245955000101', 'Bandim', [('Samsung Galaxy A15', {'cor': 'Preto', 'memória': '128 GB'}, 1)]),
          _pickup('Bissau Moda', '+245966000102', 'Praça', [('Pano di pinti', null, 2)]),
        ], notes: 'Ligar antes de chegar.'),
        _delivery(2, 'picked_up', 'KMP-9XK31B', 0, 'Mamadu Embaló', '+245966654321', 'Bairro Militar', 'Ao lado da farmácia Sabi, casa amarela',
            11.8752, -15.5998, [
          _pickup('Beleza Kriola', '+245955000103', 'Bairro Militar', [('Manteiga de karité 250 g', null, 3)]),
        ], notes: 'Pago com Orange Money.'),
        _delivery(3, 'assigned', 'KMP-7LM8R5', 45000, 'Fatumata Sané', '+245955778899', 'Bandim', 'Mercado de Bandim, banca 14',
            11.8634, -15.6037, [
          _pickup('Casa Eletro', '+245966000104', 'Chapa de Bissau', [('Ventoinha de pé 40 cm', null, 1)]),
        ]),
        _delivery(4, 'delivered', 'KMP-3PZ6W8', 18000, 'Iaia Mané', '+245955112233', 'Santa Luzia', 'Escola Santa Luzia, portão principal',
            11.8571, -15.6142, [
          _pickup('Loja Djassi', '+245955000101', 'Bandim', [('Capa de telemóvel', {'modelo': 'A15'}, 2)]),
        ], collected: 18000, assigned: '2026-12-04T14:00:00Z'),
      ];
}
