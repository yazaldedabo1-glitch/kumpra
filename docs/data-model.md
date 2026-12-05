# Modèle de données

Toutes les sommes sont en francs CFA (XOF), stockées en entiers. Les statuts sont des chaînes, typées côté PHP par les enums de `backend/app/Enums`.

| Table | Rôle | Points clés |
|---|---|---|
| `users` | Clients, vendeurs, livreurs, admins | Identifiés par `phone` (unique, E.164). `role`, `locale` (pt par défaut). Mot de passe facultatif (connexion par code SMS). |
| `shops` | Boutique d'un vendeur | `status` : pending → verified / rejected / suspended. `commission_bps` : commission propre (1000 = 10 %), sinon taux par défaut. |
| `categories` | Arborescence | `parent_id`, `name` en JSON traduit (`pt`, `kea`, `fr`). |
| `products` | Fiche produit | Appartient à une boutique et une catégorie. `status` : draft → pending_review → active / rejected / archived. |
| `product_variants` | Déclinaison vendable | `price`, `compare_at_price`, `stock`, `attributes` JSON (taille, couleur…). |
| `product_images` | Photos | Liées au produit, éventuellement à une variante, triées par `position`. |
| `addresses` | Adresses de livraison | Quartier, point de repère écrit, latitude/longitude, téléphone, WhatsApp. |
| `carts`, `cart_items` | Panier | Un panier par utilisateur, une ligne par variante. |
| `orders` | Commande client | Copie de l'adresse au moment de la commande, `payment_method`, `subtotal`, `delivery_fee`, `total`. |
| `order_items` | Lignes de commande | `shop_id` sur chaque ligne : la commande se découpe par vendeur. Copie du nom et du prix, `commission_amount`, `payout_id`. |
| `deliveries` | Course du livreur | `courier_id`, statut, `cash_to_collect`, `cash_collected`, `cash_reconciled_at` (rapprochement admin). |
| `payments` | Paiements | `method` (cash_on_delivery, orange_money), statut, `provider_reference`. |
| `payouts` | Reversements vendeurs | Période, montant brut, commission, net, statut. |
| `reviews` | Avis | Note 1 à 5, un avis par article acheté (`order_item_id` unique). |
