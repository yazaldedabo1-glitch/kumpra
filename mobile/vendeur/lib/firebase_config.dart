import 'package:firebase_core/firebase_core.dart';

/// Configuration Firebase de l'app vendeur (projet Kumpra, valeurs du fichier google-services.json
/// de l'app Android « gw.kumpra.kumpra_vendeur »). Ces valeurs ne sont pas secrètes.
///
/// null tant que l'app vendeur n'est pas ajoutée dans la console Firebase (docs/notifications-push.md) :
/// l'app regarde alors elle-même les nouvelles commandes chaque minute, et le serveur envoie le SMS.
const FirebaseOptions? firebaseOptions = null;
