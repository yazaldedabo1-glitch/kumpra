# API : connexion par téléphone

Toutes les réponses suivent la langue de l'en-tête `Accept-Language` (`pt` par défaut, `kea`, `fr`), ou celle de l'utilisateur connecté.

## 1. Demander un code
`POST /api/v1/auth/otp/request`
```json
{ "phone": "955 12 34 56", "channel": "sms" }
```
`channel` est facultatif (`whatsapp` ou `sms`) : il sert au lien « Recevoir par SMS » de l'app. Accepte les formats locaux et internationaux, normalisés en `+245955123456`. Réponse `202` :
```json
{ "message": "Enviámos um código por WhatsApp.", "phone": "+245955123456", "channel": "whatsapp", "expires_in": 600 }
```
- Code à 6 chiffres, valable 10 minutes, stocké haché.
- Un nouvel envoi au même numéro n'est possible qu'après 60 s, et 5 fois par heure au plus : sinon `429` avec `retry_after`.
- 10 requêtes par minute et par adresse IP au plus sur `/auth/*`.

## 2. Vérifier le code
`POST /api/v1/auth/otp/verify`
```json
{ "phone": "955123456", "code": "123456", "device_name": "Tecno Spark", "name": "Aminata" }
```
`name` sert seulement à la création du compte. Réponse `201` (nouveau compte) ou `200` :
```json
{ "token": "1|…", "is_new": true, "user": { "id": 1, "phone": "+245955123456", "role": "customer", "locale": "pt", … } }
```
- Code à usage unique ; 5 essais par code, ensuite il faut en demander un nouveau.
- Code faux ou expiré : `422` sur le champ `code`. Compte désactivé : `422` sur le champ `phone`.

## 3. Utiliser le jeton
En-tête `Authorization: Bearer <token>`.
- `GET /api/v1/me` : profil de l'utilisateur connecté.
- `POST /api/v1/auth/logout` : révoque le jeton courant (`204`).

## Canaux d'envoi
Les canaux sont essayés dans l'ordre de `OTP_CHANNELS`. Si un fournisseur refuse l'envoi, le suivant prend le relais. Si aucun ne fonctionne, la réponse est `503` et aucun code n'est créé.

| Canal | Fournisseur | Configuration (`.env`) |
|---|---|---|
| `whatsapp` | Meta Cloud API, modèle d'authentification avec bouton « copier le code » | `WHATSAPP_TOKEN`, `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_OTP_TEMPLATE` (défaut `kumpra_otp`) |
| `sms` | `SMS_DRIVER=log` (écrit dans `storage/logs`, par défaut) ou `SMS_DRIVER=esmsafrica` | `ESMSAFRICA_API_KEY`, `ESMSAFRICA_SENDER_ID` (défaut `Kumpra`) |

Configuration cible en production : `OTP_CHANNELS=whatsapp,sms` et `SMS_DRIVER=esmsafrica`. Par défaut (`OTP_CHANNELS=sms`, `SMS_DRIVER=log`), aucun message réel n'est envoyé.

Avant la mise en production :
1. Créer un compte WhatsApp Business sur Meta, faire approuver un modèle de catégorie « Authentication » nommé `kumpra_otp` en `pt_PT` et `fr` (le kriol n'existe pas chez Meta : le portugais sert de repli).
2. Ouvrir un compte eSMS Africa, vérifier la couverture Orange et Telecel en Guinée-Bissau, enregistrer l'identifiant d'expéditeur « Kumpra ».

Limite connue : WhatsApp accepte un envoi même si le numéro n'a pas WhatsApp, l'échec n'arrive qu'après coup. D'où le paramètre `channel=sms` pour que le client redemande le code par SMS.
