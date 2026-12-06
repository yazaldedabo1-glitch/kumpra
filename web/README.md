# Kumpra — web (Next.js)

Un seul projet Next.js pour :
- **la vitrine publique** (`/pt`, `/kea`, `/fr`) : pages produits et catégories rendues côté serveur, indexables, aperçus WhatsApp/Facebook (Open Graph, JSON-LD `Product`) ;
- **l'espace vendeur** (`/vendedor`) : demande d'ouverture de boutique, produits et variantes, photos, commandes à confirmer, revenus nets de commission ;
- **le dashboard admin** (`/admin`) : boutiques à valider, produits à vérifier, commandes et affectation des livreurs, livreurs, rapprochement du cash.

Connexion par numéro de téléphone et code (`/entrar`). Le jeton Sanctum est gardé dans un cookie `httpOnly` : le navigateur ne le voit jamais, toutes les requêtes à l'API partent du serveur Next.js. Les formulaires sont des actions serveur et fonctionnent même sans JavaScript (utile sur réseau lent).

## Lancer

```bash
cp .env.example .env.local   # API_URL vide : données de démonstration
npm install
npm run dev                  # http://localhost:3000/pt
npm test && npm run lint && npm run build
```

Avec `API_URL=https://api.exemple.gw` (adresse du serveur ; `…/api/v1` marche aussi), tout passe par l'API Laravel (catalogue mis en cache 5 minutes). Sans `API_URL`, une fausse API en mémoire (`src/lib/bo/demo-api.ts`) imite les routes : connexion avec 955 000 101 (vendeur) ou 955 000 001 (admin), code 123456.

Test de bout en bout (Playwright, mode démo) :
```bash
npm run build && DEMO_MODE=1 npx next start -p 3100 &
npm run e2e -- http://127.0.0.1:3100
```

## Organisation

- `src/app/[locale]/` : accueil, `c/[slug]` (catégorie), `p/[slug]` (produit).
- `src/app/(bo)/` : connexion, `vendedor/…`, `admin/…`, et `actions.ts` (actions serveur) ; `src/lib/bo/` : client API, textes, fausse API.
- `src/lib/catalog.ts` : accès au catalogue (API ou démo) ; `i18n.ts` : textes ; `format.ts` : FCFA et liens WhatsApp.
- Commande : bouton « Encomendar pelo WhatsApp » vers le service client (`WHATSAPP_NUMBER`) en attendant le panier web.

## Préversion statique

Avec le serveur de démo lancé (`DEMO_MODE=1`), `npm run preview -- http://127.0.0.1:3100` parcourt tout le site (vitrine, vendeur, admin) et l'enregistre en HTML statique sans JavaScript dans `preview/`, avec des liens relatifs. Les formulaires y sont inactifs : c'est un aperçu pour suivre l'avancement.
