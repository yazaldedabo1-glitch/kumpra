import 'package:geolocator/geolocator.dart';

/// Position GPS du téléphone, avec sa précision en mètres.
class GpsFix {
  const GpsFix(this.latitude, this.longitude, this.accuracy);

  final double latitude;
  final double longitude;
  final double accuracy;
}

/// Erreur de localisation : code traduit par l'app (gps_off, gps_denied, gps_denied_forever, gps_timeout).
class LocatorFailure implements Exception {
  const LocatorFailure(this.code);

  final String code;

  @override
  String toString() => code;
}

/// Source de la position (remplaçable dans les tests).
abstract class Locator {
  Future<GpsFix> current();
}

/// Position réelle via le GPS d'Android.
class DeviceLocator implements Locator {
  @override
  Future<GpsFix> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw const LocatorFailure('gps_off');
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) throw const LocatorFailure('gps_denied');
    if (permission == LocationPermission.deniedForever) throw const LocatorFailure('gps_denied_forever');
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
      return GpsFix(p.latitude, p.longitude, p.accuracy);
    } catch (_) {
      // Pas de fix à temps (intérieur, réseau faible) : on se contente de la dernière position connue.
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return GpsFix(last.latitude, last.longitude, last.accuracy);
      throw const LocatorFailure('gps_timeout');
    }
  }
}

/// Zone de livraison actuelle : Bissau (lancement). Rectangle large autour de la ville.
bool inBissau(double latitude, double longitude) => latitude > 11.80 && latitude < 11.93 && longitude > -15.70 && longitude < -15.50;
