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

## Photos produits (vendeur)
- `POST /api/v1/seller/products/{id}/images` (multipart : `image` en JPEG, PNG ou WebP, 8 Mo max ; `variant_id` facultatif). 8 photos max par produit.
- `PUT /api/v1/seller/products/{id}/images/order` avec `{ "order": [idPhoto, …] }` : la première est la photo principale.
- `DELETE /api/v1/seller/products/{id}/images/{idPhoto}`.

Chaque photo est redressée (EXIF), réduite à 1200 px de côté maximum et recompressée en WebP (qualité 75), avec une vignette carrée de 400 px pour les listes. Les réponses donnent `url`, `thumb_url`, `width` et `height`. Stockage sur le disque `IMAGES_DISK` : `public` en local (lancer `php artisan storage:link`), `s3` en production.

## Recherche
Le paramètre `q` passe par Laravel Scout :
- `SCOUT_DRIVER=collection` en développement et dans les tests : recherche simple dans les colonnes, sans serveur ;
- `SCOUT_DRIVER=meilisearch` en production : tolérance aux fautes de frappe, recherche aussi dans les noms de catégories (pt, kriol, fr) et de boutiques.

Seuls les produits visibles sont indexés. L'index est mis à jour quand un produit, une variante (prix, stock) ou le statut d'une boutique change. Mise en place sur un serveur Meilisearch :
```sh
php artisan scout:sync-index-settings
php artisan scout:import "App\Models\Product"
```

## Données de départ
`php artisan db:seed` crée les catégories du MVP : téléphones et accessoires, mode (femme, homme, enfant), cosmétiques, électroménager.
