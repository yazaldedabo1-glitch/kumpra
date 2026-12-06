# API : préparation, livraison et paiement à la livraison

## Cycle d'une commande
```
pending ──(tous les vendeurs confirment)──▶ confirmed ──(admin affecte un livreur)──▶ preparing
   ──(livreur : récupéré)──▶ out_for_delivery ──(livreur : livré + cash déclaré)──▶ delivered
                                 └──(livreur : échec)──▶ confirmed (nouvelle affectation)
```
Annulation : par le client en `pending` ou `confirmed` ; par l'admin aussi en `preparing`. Le stock est rendu.

SMS au client (dans sa langue) : commande confirmée, en route (nom et téléphone du livreur), livrée, échec de livraison.

## Vendeur
- `POST /api/v1/seller/orders/{reference}/confirm` : accepte ses articles.
- `POST /api/v1/seller/orders/{reference}/ready` : articles emballés, prêts pour le livreur.

## Admin
| Méthode | Route | Effet |
|---|---|---|
| `GET` | `/api/v1/admin/orders?status=confirmed` | Commandes, avec client, boutiques, livraisons. |
| `POST` | `/api/v1/admin/orders/{reference}/assign` | `{ "courier_id": 7 }` ; après un échec, crée une nouvelle course. |
| `POST` | `/api/v1/admin/orders/{reference}/cancel` | `reason` obligatoire. |
| `GET` / `POST` | `/api/v1/admin/couriers` | Livreurs avec courses en cours et cash détenu / création d'un livreur (`phone`, `name`). |
| `GET` | `/api/v1/admin/deliveries/pending-cash?courier_id=` | Courses livrées dont le cash n'a pas été remis, avec `cash_to_collect` et `cash_collected` pour voir les écarts. |
| `POST` | `/api/v1/admin/deliveries/{id}/reconcile` | Le livreur a remis le cash de cette course. |

## Livreur (rôle `courier`)
| Méthode | Route | Effet |
|---|---|---|
| `GET` | `/api/v1/courier/deliveries` (`?history=1`) | Courses en cours (ou terminées) : client, téléphone, point GPS, repère, lien Google Maps, boutiques où récupérer les articles, cash à encaisser. |
| `GET` | `/api/v1/courier/cash` | Cash encaissé pas encore remis. |
| `POST` | `/api/v1/courier/deliveries/{id}/pickup` | Articles récupérés : la commande part en livraison. |
| `POST` | `/api/v1/courier/deliveries/{id}/deliver` | `{ "cash_collected": 14000 }` : livré ; le paiement passe à `paid`. |
| `POST` | `/api/v1/courier/deliveries/{id}/fail` | `{ "reason": "Cliente ausente" }`. |

**Hors ligne.** Sans réseau, l'app livreur garde la course et l'action sur le téléphone, puis l'envoie
au retour du réseau. `pickup` et `deliver` acceptent alors `occurred_at` (ISO 8601) : l'heure réelle de
l'action, ramenée à maintenant si elle est dans le futur et jamais avant l'étape précédente. Si
l'action a déjà été prise en compte (réponse perdue), le serveur répond 422 et l'app recharge la course.
