# Suggestions de produits

Kumpra propose à chaque client des produits « pour lui », à partir de ce qu'il regarde, cherche, met au panier, garde en favori et achète.

## Où on les voit

| Endroit | Contenu |
|---|---|
| App client, accueil, rayon « Para si » | Suggestions personnelles en tête, puis les nouveautés en défilant |
| App client, fiche produit, « Produtos semelhantes » | Produits proches appris des clients |
| Vitrine web, accueil, « Escolhidos para si » | Suggestions du visiteur s'il a accepté le cookie, sinon « Populares agora » |
| Vitrine web, fiche produit, « Produtos semelhantes » | Mêmes produits proches que dans l'app |

## Comment ça marche (apprentissage automatique)

1. **Collecte des gestes** (`product_events`) : produit vu, recherche, ajout au panier. Les favoris et les achats sont lus directement dans leurs tables. Un client sans compte est reconnu par un identifiant anonyme (cookie `kumpra_vid` sur le site, identifiant tiré au hasard dans l'app), envoyé dans l'en-tête `X-Visitor-Id`. À la connexion, ses gestes anonymes rejoignent son compte.
2. **Apprentissage, chaque heure** (`php artisan kumpra:train-recommendations`) : filtrage collaboratif « produit à produit », la méthode d'Amazon. Chaque client donne une note implicite à chaque produit (vu 1, panier 3, favori 4, acheté 5). Deux produits sont proches quand les mêmes clients s'y intéressent (similarité cosinus, atténuée quand peu de clients les partagent). Les 20 plus proches de chaque produit sont gardés dans `product_similarities`.
3. **Suggestions pour un client** (`GET /api/v1/recommendations`) : ses gestes récents (un geste perd la moitié de son poids en 14 jours) donnent son profil. On additionne :
   - les produits proches de ceux qui l'intéressent ;
   - les produits populaires de ses 3 rayons préférés ;
   - les produits qui répondent à ses dernières recherches (Meilisearch) ;
   - puis les plus populaires du moment pour compléter.
   Les produits déjà achetés sont retirés, ceux déjà vus passent après les découvertes, seuls les produits en stock sont montrés, 3 au plus par boutique.
4. **Démarrage à froid** : sans historique (nouveau client, nouveau site), on montre les produits populaires (ventes des 90 derniers jours, vues des 30 derniers, favoris, petit bonus aux nouveautés). Les suggestions s'affinent toutes seules avec le trafic.

## Vie privée et cookies

- Site : bandeau au premier passage. « Aceitar » crée le cookie `kumpra_vid` ; « Recusar » n'en crée pas, et si le visiteur avait accepté avant, son historique est effacé sur le serveur. Le lien « Cookies e sugestões » du pied de page rouvre le choix.
- App : réglage « Sugestões personalizadas » dans Conta. Le couper efface l'historique sur le serveur et change l'identifiant du téléphone.
- L'historique est effacé après `RECOMMENDATIONS_KEEP_DAYS` jours (180 par défaut, chaque nuit à 2 h 40) et à la fermeture du compte.
- Aucune donnée n'est envoyée à un service extérieur : tout est calculé sur notre serveur.

## API

| Méthode | Route | Rôle |
|---|---|---|
| POST | `/api/v1/events` | Lot de 1 à 50 gestes `{type: view\|search\|cart, product_id, query, at}` |
| DELETE | `/api/v1/events` | Efface l'historique du compte et/ou du visiteur |
| GET | `/api/v1/recommendations?limit=20&personalized=1` | Suggestions (personalized=0 : populaires) |
| GET | `/api/v1/products/{slug}/similar?limit=12` | Produits proches d'une fiche |

Toutes fonctionnent avec ou sans jeton de connexion.

## Limites et suite

- Le calcul se fait en mémoire, en PHP : adapté à quelques centaines de milliers de gestes. Au-delà, passer le calcul dans une file d'attente ou un service dédié.
- Pistes : « souvent achetés ensemble » au panier, notifications « ce produit pourrait vous plaire », suivi des clics sur les suggestions pour mesurer ce qui marche.
