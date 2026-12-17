# API : inscription vendeur et validation admin

Toutes les routes demandent un jeton (`Authorization: Bearer …`).

## Espace vendeur
| Méthode | Route | Rôle |
|---|---|---|
| `POST` | `/api/v1/seller/shop` | Demande d'ouverture (`name`, `neighborhood` obligatoires ; `description`, `phone`, `whatsapp`). Statut `pending`. Une seule boutique par utilisateur (`409` sinon). |
| `GET` | `/api/v1/seller/shop` | Sa boutique, avec `status` et `status_reason` (motif d'un refus ou d'une suspension). |
| `PATCH` | `/api/v1/seller/shop` | Modification. Une boutique refusée repasse automatiquement en `pending`. |

Le téléphone de la boutique est par défaut celui du compte. Tout utilisateur connecté peut faire une demande ; il devient `seller` quand l'admin valide.

## Dashboard admin (rôle `admin`)
| Méthode | Route | Effet |
|---|---|---|
| `GET` | `/api/v1/admin/shops?status=pending&search=…` | Liste paginée (20), plus anciennes demandes d'abord. |
| `GET` | `/api/v1/admin/shops/{id}` | Détail avec le propriétaire. |
| `POST` | `/api/v1/admin/shops/{id}/approve` | `pending`, `rejected` ou `suspended` → `verified`. Le propriétaire devient `seller`. |
| `POST` | `/api/v1/admin/shops/{id}/reject` | `pending` → `rejected`, `reason` obligatoire. |
| `POST` | `/api/v1/admin/shops/{id}/suspend` | `verified` → `suspended`, `reason` obligatoire. |

Chaque décision envoie un SMS au vendeur, dans sa langue. Une transition impossible renvoie `422` sur le champ `status`.

## Créer le premier administrateur
```sh
php artisan kumpra:make-admin 955123456 "Nom"
```
L'admin se connecte ensuite comme tout le monde, avec son numéro et le code SMS.

## Vérification d'identité du vendeur
Avant la validation, chaque vendeur fournit un dossier : pièce d'identité (carte d'identité recto **et** verso, ou page photo du passeport) et un **selfie vidéo de 3 secondes** où il dit « 1, 2, 3 ». L'admin ne peut pas valider une boutique `pending` ou `rejected` sans dossier complet (`422` sur le champ `identity`). Exceptions : réactiver une boutique suspendue, et le compte vendeur créé par l'admin lui-même (`POST /admin/sellers`).

| Méthode | Route | Rôle |
|---|---|---|
| `GET` | `/api/v1/seller/shop/identity` | Résumé : `document_type`, `document_number`, `has_front`, `has_back`, `has_selfie`, `complete`, `missing`, `submitted_at`. Aussi dans `GET /seller/shop` (`identity`). |
| `POST` | `/api/v1/seller/shop/identity` | Multipart, champs tous facultatifs (au moins un) : `document_type` (`national_id`, `passport`), `document_number`, `front`, `back` (JPEG/PNG/WebP, 8 Mo), `selfie` (MP4, WebM, MOV, 3GP, 10 Mo). Un fichier par requête conseillé (limite serveur de 12 Mo par envoi). Un nouvel envoi remplace l'ancien fichier. Refusé (`403`) une fois la boutique validée. Un dossier complété après un refus remet la boutique en `pending`. |
| `GET` | `/api/v1/admin/shops/{id}/identity/{front\|back\|selfie}` | Admin seulement : le fichier, `Cache-Control: private, no-store`, requêtes partielles acceptées (vidéo). |

Le dossier figure aussi dans `GET /admin/shops` et `GET /admin/shops/{id}` (`identity`), jamais dans les routes publiques.

**Confidentialité** : fichiers sur le disque privé (`storage/app/private/identity/{shop_id}/`, réglable par `IDENTITY_DISK`), jamais servis par `/storage`. Photos redressées et réduites à 1600 px (JPEG). La sauvegarde nocturne les copie hors du serveur **chiffrés** (`deploy/backup.sh`).

Côté site : le vendeur remplit `/vendedor/identidade` (photos réduites dans le téléphone, vidéo enregistrée dans le navigateur avec la caméra frontale et le compte 1, 2, 3 à l'écran ; à défaut, choix d'une vidéo du téléphone). L'admin consulte chaque dossier sur `/admin/lojas/{id}`.

## Contrat vendeur
Avant la validation, le vendeur lit le contrat vendeur (portugais, kriol ou français), écrit son nom complet, coche « Li e aceito este contrato » et valide. L'admin ne peut pas valider une boutique `pending` ou `rejected` sans contrat accepté dans la version en vigueur (`422` sur le champ `contract`). Mêmes exceptions que pour le dossier d'identité.

Textes : `backend/resources/contracts/seller/{version}/{pt,kea,fr}.md` (`{company}`, `{commission}` et `{confirm_hours}` sont remplacés ; la commission est celle de la boutique). Version en vigueur : `SELLER_CONTRACT_VERSION` (défaut `2026-12`). Nouvelle version = nouveau dossier + nouvelle valeur : chaque vendeur voit un bandeau jusqu'à l'acceptation. Raison sociale : `SELLER_CONTRACT_COMPANY`.

| Méthode | Route | Rôle |
|---|---|---|
| `GET` | `/api/v1/seller-contract` | Public (sans jeton) : même texte, commission par défaut, pour le formulaire d'inscription. |
| `GET` | `/api/v1/seller/contract` | `version`, `texts.{pt,kea,fr}.{title,body}` (markdown simple), `accepted` (dernière acceptation), `needs_acceptance`. Accessible aussi sans boutique (commission par défaut). |
| `POST` | `/api/v1/seller/contract` | `version`, `locale`, `signer_name` (3 caractères min.), `accepted: true`, `channel` (`app-vendeur`, `web`). `201` ; une seconde acceptation de la même version renvoie la première (`200`). Version périmée : `422` sur `version`. |
| `GET` | `/api/v1/seller/contract/copy` | Copie PDF du contrat accepté. |
| `GET` | `/api/v1/seller/contract/copy-link` | `{url}` : lien signé valable 15 min vers la copie PDF (ouvert dans le navigateur du téléphone). |
| `GET` | `/api/v1/admin/shops/{id}/contract[?version=…]` | Admin : copie PDF. Résumé aussi dans `GET /admin/shops[/{id}]` (`contract`). |

**Preuve gardée** (`seller_agreements`) : texte exact présenté (commission comprise) et son empreinte SHA-256, langue lue, nom saisi, téléphone du compte, date, adresse IP, navigateur, canal. La copie PDF reprend le texte et ce bloc de signature.

Côté site : `/vendedor/contrato` (vendeur), bloc « Contrato de vendedor » sur `/admin/lojas/{id}` avec la copie PDF, badge dans la liste des boutiques. Côté mobile : app `mobile/vendeur`.
