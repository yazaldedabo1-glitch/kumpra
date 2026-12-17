# Kumpra — instructions pour Claude

Kumpra (« acheter » en kriol) est une marketplace en ligne pour la Guinée-Bissau, inspirée de Jumia et Amazon mais adaptée aux réalités locales. Brief complet : `docs/brief.md`.

## Vision et modèle
- Marketplace : les vendeurs listent eux-mêmes leurs produits. Kumpra ne détient pas de stock au départ.
- Revenus : commission sur chaque vente, frais de livraison, plus tard mise en avant payante.
- Lancement : Bissau uniquement, puis les régions.
- Cible MVP : 20 à 50 vendeurs vérifiés ; catégories téléphones et accessoires, mode, cosmétiques, électroménager.

## Réalités locales (à respecter dans chaque fonctionnalité)
- **Paiement** : paiement à la livraison (cash) obligatoire, plus mobile money (Orange Money, puis Telecel Money).
- **Adresses** : pas d'adressage formel. Une adresse = point GPS + quartier + point de repère écrit + téléphone/WhatsApp.
- **Connexion** : réseau instable et cher. Réponses API légères, pagination, images compressées, cache hors-ligne côté mobile, Android d'entrée de gamme.
- **Langues** : portugais et kriol en priorité, français en option. Aucun texte en dur : tout passe par l'i18n (`pt`, `kea`/kriol, `fr`).
- **Confiance** : vendeurs vérifiés, vraies photos, suivi de commande par SMS/WhatsApp, avis clients.
- **Livraison** : livreurs à moto, plus tard points relais.
- **Monnaie** : franc CFA (XOF), montants stockés en entiers (pas de décimales).

## Stack
| Couche | Choix |
|---|---|
| Backend / API | Laravel, API REST, authentification Sanctum |
| Base de données | MySQL 8, utf8mb4 |
| Web (vitrine, espace vendeur, admin) | Next.js (rendu serveur pour les aperçus WhatsApp/Facebook) |
| Mobile (client, livreur) | Flutter |
| Files d'attente et cache | Redis |
| Recherche | Meilisearch via Laravel Scout |
| Images | Stockage compatible S3, compression automatique |
| Notifications | Firebase Cloud Messaging, SMS, WhatsApp |
| Hébergement | Serveur en Europe (Paris ou Lisbonne) |

Supabase est écarté (doublon avec Laravel). Une seule API Laravel sert toutes les applications.

## Structure du dépôt (monorepo)
```
backend/          API Laravel
web/              Next.js : vitrine publique, espace vendeur, dashboard admin
mobile/client/    App Flutter client
mobile/livreur/   App Flutter livreur
mobile/vendeur/   App Flutter vendeur (ouverture de boutique, commandes, produits)
docs/             Brief, décisions d'architecture, spécifications API
```

## Applications
1. **App client** (Flutter) : catalogue, recherche, panier, commande, choix du paiement, suivi de livraison, avis.
2. **App livreur** (Flutter) : courses assignées, navigation GPS, appel du client, confirmation de livraison et de l'argent encaissé.
3. **Espace vendeur** (Next.js) : inscription, produits et photos, stock, commandes reçues, revenus.
4. **Dashboard admin** (Next.js) : validation des vendeurs, modération, commandes, affectation des livreurs, rapprochement du cash, statistiques.
5. **Vitrine publique** (Next.js) : pages produits indexables et partageables.

## Périmètre du MVP
Inclus : connexion par téléphone + code SMS ; inscription vendeur validée par l'admin ; catalogue avec catégories, recherche, filtres ; panier et commande multi-vendeurs ; paiement à la livraison puis Orange Money ; livraison dans Bissau avec GPS et repère ; app livreur basique ; notifications de statut ; admin et espace vendeur essentiels.

Plus tard : Telecel Money, régions, points relais, avis avancés, promotions et coupons, mise en avant payante, fidélité. Ne pas les implémenter sans demande explicite.

## Modèle de données (première ébauche)
- `users` : clients, vendeurs, livreurs, admins (rôles)
- `shops` : boutique d'un vendeur, statut de vérification
- `categories` : arborescence
- `products`, `product_variants` : prix, stock, attributs (taille, couleur…) en JSON
- `product_images`
- `addresses` : latitude, longitude, quartier, point de repère, téléphone
- `carts`, `cart_items`
- `orders` découpées en `order_items` par vendeur
- `deliveries` : livreur assigné, statut, montant encaissé
- `payments` : méthode (cash, orange_money…), statut, référence
- `payouts` : reversements aux vendeurs moins la commission
- `reviews`

## Conventions
- Code, noms de tables et de variables en anglais ; documentation et messages de commit en français.
- API versionnée sous `/api/v1`, réponses JSON via API Resources Laravel.
- Toute nouvelle fonctionnalité backend vient avec ses tests (Pest/PHPUnit).
- Branches : `main` protégée, travail sur `feat/…`, `fix/…`, fusion par pull request.
- Jamais de secrets dans le dépôt : `.env` ignoré, `.env.example` à jour.

## Feuille de route immédiate
1. Initialiser Laravel dans `backend/` avec MySQL.
2. Créer les migrations du modèle de données.
3. Authentification par numéro de téléphone avec code SMS (Sanctum).
