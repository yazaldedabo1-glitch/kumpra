# API : connexion par téléphone

Toutes les réponses suivent la langue de l'en-tête `Accept-Language` (`pt` par défaut, `kea`, `fr`), ou celle de l'utilisateur connecté.

## 1. Demander un code
`POST /api/v1/auth/otp/request`
```json
{ "phone": "955 12 34 56" }
```
Accepte les formats locaux et internationaux, normalisés en `+245955123456`. Réponse `202` :
```json
{ "message": "Enviámos um código por SMS.", "phone": "+245955123456", "expires_in": 600 }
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

## Envoi des SMS
L'envoi passe par l'interface `App\Contracts\SmsSender`. Le pilote `log` (par défaut, `SMS_DRIVER=log`) écrit le SMS dans `storage/logs` : aucun SMS réel n'est envoyé tant qu'un fournisseur n'est pas branché.
