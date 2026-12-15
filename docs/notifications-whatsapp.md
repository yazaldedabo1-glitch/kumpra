# Messages de suivi par WhatsApp

Kumpra envoie un message au client et aux vendeurs à chaque étape d'une commande. Par défaut ces messages partent par **SMS** (`NOTIFY_CHANNELS=sms`). WhatsApp coûte moins cher et inspire plus confiance ; il s'active quand les modèles ci-dessous sont **approuvés par Meta**.

## Pourquoi des modèles

WhatsApp n'autorise un message envoyé à l'initiative d'une entreprise (hors réponse dans les 24 h) que s'il suit un modèle (*template*) de catégorie **Utility** validé par Meta. Le texte est fixe ; seules les variables `{{1}}`, `{{2}}`… changent.

## Activer

1. Dans le WhatsApp Manager du compte Kumpra (même compte que le code de connexion), créer les 9 modèles ci-dessous, catégorie **Utility**, en **portugais (pt_PT)** et en **français (fr)**. Meta ne propose pas le kriol : les clients en kriol reçoivent la version portugaise.
2. Attendre l'approbation (souvent quelques minutes, parfois 24 h).
3. Dans le `.env` du serveur : `NOTIFY_CHANNELS=whatsapp,sms` (avec `WHATSAPP_TOKEN` et `WHATSAPP_PHONE_NUMBER_ID` déjà remplis pour le code de connexion).

Si un client n'a pas WhatsApp, si un modèle manque ou si Meta refuse l'envoi, le message part automatiquement par SMS.

## Modèles (nom, variables dans l'ordre, texte portugais proposé)

| Nom du modèle | Variables | Texte (pt_PT) |
|---|---|---|
| `kumpra_encomenda_registada` | 1 référence, 2 total | A sua encomenda {{1}} foi registada. Total a pagar na entrega: {{2}} XOF. Obrigado! |
| `kumpra_encomenda_paga` | 1 référence, 2 total | Pagamento Orange Money recebido. A encomenda {{1}} de {{2}} XOF está confirmada. Obrigado! |
| `kumpra_encomenda_confirmada` | 1 référence | A sua encomenda {{1}} foi confirmada pelos vendedores. Avisaremos quando sair para entrega. |
| `kumpra_encomenda_cancelada` | 1 référence | A encomenda {{1}} foi cancelada. Se tiver dúvidas, responda a esta mensagem. |
| `kumpra_vendedor_nova_encomenda` | 1 référence, 2 nombre d'articles | Nova encomenda {{1}} ({{2}} artigo(s)). Prepare-a na sua área de vendedor. |
| `kumpra_vendedor_encomenda_cancelada` | 1 référence | A encomenda {{1}} foi cancelada. Não a prepare nem a entregue. |
| `kumpra_entrega_a_caminho` | 1 référence, 2 nom du livreur, 3 téléphone du livreur | A sua encomenda {{1}} está a caminho. Estafeta {{2}}, tel. {{3}}. Prepare o pagamento. |
| `kumpra_entrega_feita` | 1 référence | Encomenda {{1}} entregue. Obrigado pela confiança! |
| `kumpra_entrega_falhada` | 1 référence | Não conseguimos entregar a encomenda {{1}}. Vamos contactá-lo para uma nova entrega. |

Les messages aux vendeurs sur leur boutique (validée, refusée, suspendue) et les alertes de stock bas (seuil `LOW_STOCK_THRESHOLD`, 2 par défaut, puis rupture) restent en SMS : ils sont rares.

La correspondance clé de message → modèle est dans `backend/config/services.php` (`whatsapp.templates`).
