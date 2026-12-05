# Kumpra — web (Next.js)

Vitrine publique : pages produits et catégories rendues côté serveur (indexables, aperçus WhatsApp/Facebook avec Open Graph et JSON-LD `Product`), en portugais, kriol et français (`/pt`, `/kea`, `/fr`). L'espace vendeur et le dashboard admin viendront dans ce même projet.

## Lancer

```bash
cp .env.example .env.local   # API_URL vide : données de démonstration
npm install
npm run dev                  # http://localhost:3000/pt
npm test && npm run lint && npm run build
```

Avec `API_URL=https://…/api/v1`, le catalogue vient de l'API Laravel (`/categories`, `/products`, `/products/{slug}`), mis en cache 5 minutes.

## Organisation

- `src/app/[locale]/` : accueil, `c/[slug]` (catégorie), `p/[slug]` (produit).
- `src/lib/catalog.ts` : accès au catalogue (API ou démo) ; `i18n.ts` : textes ; `format.ts` : FCFA et liens WhatsApp.
- Commande : bouton « Encomendar pelo WhatsApp » vers le service client (`WHATSAPP_NUMBER`) en attendant le panier web.

## Préversion statique

`npm run preview` exporte le site en HTML statique sans JavaScript (`preview/`), avec des liens relatifs : utilisé pour montrer l'avancement sans serveur.
