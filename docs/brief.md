# Kumpra — Brief du projet (5 décembre 2026)

Source vivante : https://claude.ai/artifact/6Kdd8QhqoCyKsWZKdP82ie

Ce fichier est une copie du brief au moment de la création du dépôt. Le résumé opérationnel est dans `CLAUDE.md` à la racine.

## 1. Vision et modèle
- Marketplace où les vendeurs listent eux-mêmes leurs produits ; pas de stock au départ.
- Revenus : commission sur chaque vente, frais de livraison, plus tard mise en avant payante.
- Lancement à Bissau, puis les régions.
- Cible MVP : 20 à 50 vendeurs vérifiés (téléphones et accessoires, mode, cosmétiques, électroménager).

## 2. Réalités locales
- Paiement à la livraison obligatoire, plus Orange Money et Telecel Money.
- Pas d'adressage formel : point GPS, point de repère écrit, téléphone ou WhatsApp.
- Réseau instable et cher : appli légère, images compressées, cache hors-ligne, Android d'entrée de gamme.
- Portugais et kriol en priorité, français en option.
- Confiance : vendeurs vérifiés, vraies photos, suivi SMS/WhatsApp, avis.
- Livreurs à moto, points relais dans des boutiques de quartier.

## 3. Stack
Laravel (Sanctum), MySQL 8 utf8mb4, Next.js, Flutter, Redis, Meilisearch via Scout, stockage S3 avec compression, FCM + SMS + WhatsApp, hébergement en Europe (Paris ou Lisbonne). Supabase écarté (doublon avec Laravel). Next.js choisi pour le rendu serveur des aperçus de liens WhatsApp/Facebook.

## 4. Applications
App client (Flutter), app livreur (Flutter), espace vendeur (Next.js), dashboard admin (Next.js), vitrine publique (Next.js), une seule API Laravel.

## 5. MVP
Inclus : connexion téléphone + SMS, inscription vendeur validée, catalogue/recherche/filtres, panier et commande multi-vendeurs, paiement à la livraison puis Orange Money, livraison Bissau GPS + repère, app livreur basique, notifications de statut, admin et espace vendeur essentiels.
Plus tard : Telecel Money, régions, points relais, avis avancés, promotions, mise en avant payante, fidélité.

## 6. Modèle de données
users, shops, categories, products, product_variants, product_images, addresses, carts, cart_items, orders, order_items, deliveries, payments, payouts, reviews.
