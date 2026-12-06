import 'package:firebase_core/firebase_core.dart';

/// Configuration Firebase de l'app client (projet Kumpra, valeurs du fichier google-services.json).
/// Ces valeurs ne sont pas secrètes : elles identifient l'app auprès de Firebase. Firebase ne sert
/// qu’à recevoir les notifications push ; si Firebase ne démarre pas, l’app marche sans push.
/// Voir docs/notifications-push.md.
const FirebaseOptions firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCwv0ng_egvW0-wIuCpHc6f0oIdQ-E9Ji8',
  appId: '1:753592234915:android:8dd66cad7c9057e6c86016',
  messagingSenderId: '753592234915',
  projectId: 'kumpra-7d8da',
);
