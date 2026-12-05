# API : catalogue

Tous les prix sont en XOF (entiers). Les noms de catégories suivent la langue (`Accept-Language` : `pt`, `kea`, `fr`).

## Public (sans connexion)
| Méthode | Route | Notes |
|---|---|---|
| `GET` | `/api/v1/categories` | Arborescence des catégories actives. |
| `GET` | `/api/v1/products` | Produits visibles : actifs, boutique vérifiée, au moins une variante. Filtres : `q`, `category` (slug ou id, sous-catégories incluses), `shop` (slug), `min_price`, `max_price`, `in_stock`, `sort` (`newest`, `price_asc`, `price_desc`), `per_page` (≤ 50). |
| `GET` | `/api/v1/products/{slug}` | Fiche produit avec variantes, images, boutique, catégorie. |
| `GET` | `/api/v1/shops/{slug}` | Boutique vérifiée. Ses produits : `/api/v1/products?shop={slug}`. |

## Vendeur (boutique vérifiée)
`GET/POST /api/v1/seller/products`, `GET/PATCH/DELETE /api/v1/seller/products/{id}`

```json
{
  "name": "Sandálias de couro",
  "category_id": 3,
  "description": "…",
  "draft": false,
  "variants": [
    { "price": 7500, "stock": 3, "attributes": { "taille": "40" } },
    { "price": 7500, "compare_at_price": 9000, "stock": 0, "attributes": { "taille": "42" } }
  ]
}
```
- Un nouveau produit part en modération (`pending_review`), ou reste en `draft` si `draft: true`.
- En modification, `variants` remplace la liste : une variante envoyée avec son `id` est mise à jour, sans `id` elle est créée, absente elle est supprimée.
- Prix et stock changent sans nouvelle validation. Changer le nom, la description ou la catégorie d'un produit actif le renvoie en modération ; un produit refusé repasse en modération dès qu'il est modifié.
- `DELETE` archive le produit (conservé pour l'historique des commandes).

## Admin
- `GET /api/v1/admin/products?status=pending_review`, `POST …/{id}/approve`, `POST …/{id}/reject` (`reason` obligatoire).
- `GET/POST /api/v1/admin/categories`, `PATCH/DELETE /api/v1/admin/categories/{id}` : `name` = `{ "pt": "…", "kea": "…", "fr": "…" }` (pt obligatoire). Une catégorie qui contient des produits ou des sous-catégories ne peut pas être supprimée (`409`) : la désactiver avec `is_active: false`.

## Données de départ
`php artisan db:seed` crée les catégories du MVP : téléphones et accessoires, mode (femme, homme, enfant), cosmétiques, électroménager.

## Pas encore fait
- Envoi et compression des photos produits.
- Recherche Meilisearch (Laravel Scout) : la recherche `q` utilise pour l'instant une simple recherche SQL.
