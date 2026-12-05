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
