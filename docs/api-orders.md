# API : adresses, panier et commandes

Toutes les routes demandent un jeton. Montants en XOF (entiers).

## Adresses de livraison
`GET/POST /api/v1/addresses`, `PATCH/DELETE /api/v1/addresses/{id}`

```json
{ "label": "Casa", "neighborhood": "Bairro Militar", "landmark": "Atrás da escola, casa amarela",
  "latitude": 11.877, "longitude": -15.603, "phone": "955123456", "whatsapp": "966112233", "is_default": true }
```
- Point GPS obligatoire (dans les limites de la Guinée-Bissau), quartier et point de repère écrit obligatoires ; téléphone du compte par défaut.
- `deliverable` indique si le point est dans la zone livrée (Bissau : 15 km autour du centre pour le MVP, `DELIVERY_ZONE_RADIUS_KM`).
- La première adresse devient l'adresse par défaut.

## Panier
| Méthode | Route | Effet |
|---|---|---|
| `GET` | `/api/v1/cart` | Panier regroupé par boutique : articles, sous-totaux, `delivery_fee`, `has_problems`. |
| `POST` | `/api/v1/cart/items` | `{ "variant_id": 12, "quantity": 2 }` ; s'additionne si l'article y est déjà. |
| `PATCH` | `/api/v1/cart/items/{id}` | `{ "quantity": 3 }` |
| `DELETE` | `/api/v1/cart/items/{id}` / `/api/v1/cart` | Retire un article / vide le panier. |

Chaque article porte `problem` : `null`, `unavailable` (produit retiré ou boutique suspendue), `out_of_stock` ou `insufficient_stock`. Les articles en problème ne comptent pas dans le total.

Frais de livraison : `DELIVERY_BASE_FEE` (1 000) pour la première boutique + `DELIVERY_EXTRA_SHOP_FEE` (500) par boutique supplémentaire. **Valeurs provisoires.**

## Commande
`POST /api/v1/orders` avec l'en-tête facultatif `Idempotency-Key` (recommandé : un identifiant généré par l'app pour chaque tentative ; si la requête est renvoyée après une coupure réseau, la même commande est renvoyée au lieu d'en créer une seconde).
```json
{ "address_id": 4, "payment_method": "cash_on_delivery", "notes": "Ligar antes de chegar" }
```
- Refusée si le panier est vide, si un article n'est plus disponible dans la quantité demandée, ou si l'adresse est hors zone.
- Les stocks sont verrouillés et décrémentés dans la même transaction.
- L'adresse est copiée dans la commande. Chaque ligne garde le prix, le nom, la boutique et la commission.
- Sont créés : un paiement `pending` et une livraison `pending` avec `cash_to_collect` = total (paiement à la livraison).
- SMS au client (référence, total) et à chaque vendeur concerné.
- Référence du type `KP-7F3K9Q` (sans 0, O, 1 ni I, pour être dictée au téléphone).

`GET /api/v1/orders`, `GET /api/v1/orders/{reference}`, `POST /api/v1/orders/{reference}/cancel` (possible tant que la commande est `pending` ou `confirmed` ; le stock est rendu).

## Vendeur
`GET /api/v1/seller/orders` : commandes contenant des articles de sa boutique, avec uniquement ces articles, le total boutique, la commission Kumpra et le net.

## Commission
`DEFAULT_COMMISSION_BPS` (1000 = 10 %) ou `shops.commission_bps` pour un taux propre à une boutique. **Valeur provisoire, à fixer avec les associés avant la mise en production.**
