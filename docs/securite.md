# Sécurité : les 20 points vérifiés (décembre 2026)

| # | Point | État | Où / comment |
|---|---|---|---|
| 1 | Vraie connexion | OK | Numéro + code SMS/WhatsApp, jeton Sanctum (`AuthController`, `OtpService`) |
| 2 | Mots de passe chiffrés | OK | Pas de mot de passe ; les codes SMS sont stockés hachés (bcrypt) |
| 3 | Clés API sur le serveur | OK | Clés Orange Money, SMS, WhatsApp, FCM dans le `.env` du serveur. La clé Firebase des apps est publique par nature : la restreindre dans Google Cloud (voir plus bas) |
| 4 | Chacun ne voit que ses données | OK | Adresses, panier, commandes, avis, boutique, produits, livraisons : contrôle du propriétaire dans chaque contrôleur (404 sinon) |
| 5 | HTTPS partout | Prêt | En production : liens forcés en HTTPS (`URL::forceHttps`), en-tête HSTS (API et web). Le certificat se pose chez l'hébergeur |
| 6 | Formulaires validés côté serveur | OK | `$request->validate()` partout |
| 7 | XSS bloqué | OK | React/Next échappe tout ; seul le JSON-LD produit est injecté, avec `<` échappé. En-têtes `nosniff`, `X-Frame-Options` |
| 8 | Requêtes paramétrées | OK | Eloquent / requêtes liées ; les `Raw` ne contiennent aucune donnée saisie |
| 9 | Limite de tentatives de connexion | OK | 10 requêtes/min par IP, 60 s entre deux codes, 5 codes/heure, 5 essais par code |
| 10 | Protection CSRF | OK | L'API utilise un jeton (pas de cookie) ; le web passe par les Server Actions de Next (contrôle d'origine intégré), cookie `SameSite=Lax` |
| 11 | Cookies de session sécurisés | OK | Cookie web `httpOnly`, `secure` en production, `SameSite=Lax` ; `SESSION_SECURE_COOKIE=true` en production |
| 12 | Liens qui expirent | Corrigé | Codes SMS : 10 min. Jetons de connexion : **expirent après 60 jours sans utilisation** (`TOKEN_IDLE_DAYS`), effacés chaque nuit |
| 13 | Limites d'upload | OK | Images jpeg/png/webp, taille max (`kumpra.images.max_upload_kb`), 8 photos max par produit |
| 14 | Pages admin verrouillées | OK | `role:admin` sur l'API, `requireUser(['admin'])` sur chaque page web |
| 15 | Prix revérifiés sur le serveur | OK | Le total de commande vient du prix en base (`CheckoutService`), jamais du client |
| 16 | Mode debug coupé en production | Corrigé | `APP_DEBUG` forcé à `false` si `APP_ENV=production` |
| 17 | Paquets vulnérables à jour | Corrigé | Laravel 13.46, Guzzle 7.17.5 (7 alertes corrigées). `npm audit` web : 0 |
| 18 | Paquets inutiles supprimés | OK | Dépendances minimales ; l'outillage Vite du backend sert à `php artisan dev` |
| 19 | Historique git scanné | OK | Aucun secret serveur trouvé ; seule la clé Firebase publique des apps |
| 20 | Clés fuitées changées | À faire par Yaz | Restreindre la clé Firebase (ci-dessous) ; changer toute clé qui aurait été partagée par message |

## Côté apps mobiles
- Sauvegarde Android désactivée (`allowBackup=false`) : le jeton de connexion ne part pas dans les sauvegardes du téléphone.

## À faire par Yaz (comptes nécessaires)
1. **Clé Firebase** : console Google Cloud > projet `kumpra-7d8da` > Identifiants > clé Android > restreindre aux apps Android (nom du paquet + empreinte SHA-1) et aux API Firebase.
2. **Mise en ligne** : `APP_ENV=production`, `APP_DEBUG=false`, `SESSION_SECURE_COOKIE=true`, certificat HTTPS (Let's Encrypt) chez l'hébergeur, apps compilées avec `API_URL=https://…`.
3. **Clés de production** (Orange Money, SMS, WhatsApp) : seulement dans le `.env` du serveur, jamais par e-mail ou WhatsApp.
