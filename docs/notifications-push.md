# Notifications push (Firebase Cloud Messaging)

Firebase ne sert **que de canal d'envoi** vers les téléphones Android. Les données de Kumpra restent
dans MySQL sur notre serveur. FCM est gratuit et sans limite de messages (plan « Spark », sans carte bancaire).

## Fonctionnement
1. L'app (client ou livreur) obtient un jeton FCM et l'envoie après la connexion : `POST /api/v1/devices {token, app}`.
2. À la déconnexion, l'app envoie `device_token` avec `POST /api/v1/auth/logout` : le téléphone ne reçoit plus rien.
3. Le serveur essaie les canaux de `NOTIFY_CHANNELS` dans l'ordre. Avec `push,sms` :
   - la personne a l'app installée et connectée → notification push (gratuite), **pas de SMS** ;
   - pas d'app, ou jeton refusé (app désinstallée) → SMS. Un jeton refusé est supprimé.
4. Texte de la notification = texte du SMS (fichiers `lang/`), dans la langue de la personne.
   Données jointes : `key` (type de message) et `reference` (commande à ouvrir).

## Mise en place (une seule fois)
1. https://console.firebase.google.com → « Créer un projet » **Kumpra**, sans Google Analytics.
2. Ajouter deux apps Android :
   - `gw.kumpra.kumpra_client` (Kumpra)
   - `gw.kumpra.kumpra_livreur` (Kumpra Livreur)
   - `gw.kumpra.kumpra_vendeur` (Kumpra Vendedor) → `mobile/vendeur/lib/firebase_config.dart`
     (tant qu'elle n'y est pas, l'app vendeur regarde les commandes chaque minute et le serveur envoie le SMS)
   Recopier les valeurs de chaque `google-services.json` (project_id, project_number,
   mobilesdk_app_id, api_key) dans `mobile/client/lib/firebase_config.dart` et
   `mobile/livreur/lib/firebase_config.dart`. Ces valeurs ne sont pas secrètes.
   Pas de plugin Gradle google-services : l'app démarre Firebase avec ces valeurs,
   et si Firebase ne démarre pas (pas de Google Play…), elle marche normalement, sans push.
3. Paramètres du projet → Comptes de service → « Générer une nouvelle clé privée ».
   Ce fichier JSON est **secret** : ne jamais le mettre dans le dépôt ni le coller dans un chat.
   Le garder hors du dépôt (ex. `C:\src\kumpra-secrets\firebase-admin.json`), puis le copier sur le serveur.
4. Sur le serveur (`.env`) :
   ```
   PUSH_DRIVER=fcm
   FCM_CREDENTIALS=/chemin/vers/firebase-admin.json
   NOTIFY_CHANNELS=push,sms
   ```

## Côté apps
- Client : notification reçue app ouverte → bandeau et liste des commandes rechargée ;
  notification touchée → la commande s'ouvre (`data.reference`).
- Livreur : nouvelle course (`delivery.push_courier_assigned`) → liste rechargée.
  Ce message part **seulement** en push (pas de SMS payant pour l'équipe).
- Android 13+ : l'app demande l'autorisation d'afficher les notifications après la connexion.
- En mode démo (sans `API_URL`), Firebase n'est pas démarré.

## Développement
`PUSH_DRIVER=log` (par défaut) écrit les notifications dans `storage/logs` au lieu de les envoyer.
