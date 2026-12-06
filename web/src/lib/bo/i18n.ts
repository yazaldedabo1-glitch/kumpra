// Textes de l'espace vendeur et de l'admin : portugais (référence), kriol (à faire relire), français.
import type { Locale } from '../i18n.ts';

type Entry = Record<Locale, string>;
const d = (pt: string, kea: string, fr: string): Entry => ({ pt, kea, fr });

const dict = {
  // connexion
  login_title: d('Entrar na Kumpra', 'Entra na Kumpra', 'Se connecter à Kumpra'),
  login_text: d('Espaço dos vendedores e da equipa Kumpra.', 'Lugar di bendedoris ku ekipa di Kumpra.', 'Espace des vendeurs et de l’équipe Kumpra.'),
  phone: d('Número de telemóvel', 'Numeru di telefoni', 'Numéro de téléphone'),
  send_code: d('Receber o código', 'Risibi kodigu', 'Recevoir le code'),
  code: d('Código recebido', 'Kodigu ku bu risibi', 'Code reçu'),
  code_sent_to: d('Enviámos um código para', 'No manda un kodigu pa', 'Nous avons envoyé un code au'),
  enter: d('Entrar', 'Entra', 'Se connecter'),
  other_number: d('Usar outro número', 'Usa otru numeru', 'Utiliser un autre numéro'),
  logout: d('Sair', 'Sai', 'Se déconnecter'),
  demo_login: d('Demonstração: use 955 000 101 (vendedor) ou 955 000 001 (admin), código 123456.', 'Demonstrason: usa 955 000 101 (bendedor) o 955 000 001 (admin), kodigu 123456.', 'Démonstration : 955 000 101 (vendeur) ou 955 000 001 (admin), code 123456.'),
  role_denied: d('Esta conta não tem acesso a esta área.', 'Es konta ka tene asesu na es parti.', 'Ce compte n’a pas accès à cet espace.'),
  demo_banner: d('Modo demonstração: os dados são fictícios e não são guardados.', 'Modu demonstrason: dadus i di mentira i e ka ta guardadu.', 'Mode démonstration : données fictives, non enregistrées.'),

  // navigation
  seller_space: d('Espaço vendedor', 'Lugar di bendedor', 'Espace vendeur'),
  admin_space: d('Administração', 'Administrason', 'Administration'),
  overview: d('Resumo', 'Rezumu', 'Résumé'),
  products: d('Produtos', 'Produtus', 'Produits'),
  orders: d('Encomendas', 'Pididus', 'Commandes'),
  revenue: d('Receitas', 'Ganhus', 'Revenus'),
  shop: d('Loja', 'Loja', 'Boutique'),
  shops: d('Lojas', 'Lojas', 'Boutiques'),
  couriers: d('Estafetas', 'Estafetas', 'Livreurs'),
  cash: d('Caixa', 'Kaxa', 'Caisse'),
  reviews: d('Avaliações', 'Avaliasons', 'Avis'),

  // boutique
  shop_request_title: d('Abrir a sua loja na Kumpra', 'Abri bu loja na Kumpra', 'Ouvrir votre boutique sur Kumpra'),
  shop_request_text: d('A equipa Kumpra verifica cada loja antes da publicação.', 'Ekipa di Kumpra ta verifika kada loja antis di publika.', 'L’équipe Kumpra vérifie chaque boutique avant publication.'),
  shop_name: d('Nome da loja', 'Nomi di loja', 'Nom de la boutique'),
  neighborhood: d('Bairro', 'Bairu', 'Quartier'),
  description: d('Descrição', 'Diskrison', 'Description'),
  whatsapp: d('WhatsApp', 'WhatsApp', 'WhatsApp'),
  send_request: d('Enviar pedido', 'Manda pididu', 'Envoyer la demande'),
  save: d('Guardar', 'Guarda', 'Enregistrer'),
  saved: d('Guardado.', 'Guardadu.', 'Enregistré.'),
  status_pending: d('Em verificação', 'Na verifikason', 'En vérification'),
  status_verified: d('Verificada', 'Verifikadu', 'Vérifiée'),
  status_rejected: d('Recusada', 'Rekuzadu', 'Refusée'),
  status_suspended: d('Suspensa', 'Suspendidu', 'Suspendue'),
  shop_pending_note: d('O seu pedido está a ser analisado. Recebe um SMS quando for aprovado.', 'Bu pididu sta na analiza. Bu na risibi SMS ora ku i aprovadu.', 'Votre demande est en cours d’examen. Vous recevrez un SMS à la validation.'),
  reason: d('Motivo', 'Motivu', 'Motif'),

  // produits
  new_product: d('Novo produto', 'Produtu nobu', 'Nouveau produit'),
  edit_product: d('Editar produto', 'Muda produtu', 'Modifier le produit'),
  name: d('Nome', 'Nomi', 'Nom'),
  category: d('Categoria', 'Kategoria', 'Catégorie'),
  variants: d('Variantes (cor, tamanho…)', 'Variantis (kor, tamañu…)', 'Variantes (couleur, taille…)'),
  variant: d('Variante', 'Varianti', 'Variante'),
  variant_hint: d('Ex.: Preto, M, 128 GB. Vazio se só existe um modelo.', 'Ezemplu: Pretu, M, 128 GB. Dexa limpu si i ten son un modelu.', 'Ex. : Noir, M, 128 Go. Laisser vide s’il n’y a qu’un modèle.'),
  price: d('Preço (FCFA)', 'Presu (FCFA)', 'Prix (FCFA)'),
  old_price: d('Preço antigo', 'Presu antigu', 'Ancien prix'),
  stock: d('Stock', 'Stock', 'Stock'),
  add_variant: d('Mais uma variante', 'Mas un varianti', 'Ajouter une variante'),
  save_draft: d('Guardar rascunho', 'Guarda rasunhu', 'Enregistrer le brouillon'),
  submit_review: d('Enviar para verificação', 'Manda pa verifikason', 'Envoyer pour vérification'),
  photos: d('Fotos', 'Fotus', 'Photos'),
  photos_note: d('Fotos reais do produto, até 8. São comprimidas automaticamente.', 'Fotus di bardadi di produtu, ti 8. E ta kumprimidu sozinhu.', 'Vraies photos du produit, jusqu’à 8. Compressées automatiquement.'),
  upload: d('Enviar foto', 'Manda fotu', 'Envoyer la photo'),
  archive: d('Arquivar', 'Arkiva', 'Archiver'),
  no_products: d('Ainda não tem produtos.', 'Inda bu ka tene produtu.', 'Vous n’avez pas encore de produits.'),
  p_draft: d('Rascunho', 'Rasunhu', 'Brouillon'),
  p_pending_review: d('Em verificação', 'Na verifikason', 'En vérification'),
  p_active: d('Publicado', 'Publikadu', 'Publié'),
  p_rejected: d('Recusado', 'Rekuzadu', 'Refusé'),
  p_archived: d('Arquivado', 'Arkivadu', 'Archivé'),
  out_of_stock: d('Esgotado', 'Kaba', 'Épuisé'),
  edit: d('Editar', 'Muda', 'Modifier'),

  // commandes
  reference: d('Referência', 'Referénsia', 'Référence'),
  date: d('Data', 'Data', 'Date'),
  items: d('Artigos', 'Kusas', 'Articles'),
  total: d('Total', 'Total', 'Total'),
  commission: d('Comissão Kumpra', 'Komison Kumpra', 'Commission Kumpra'),
  net: d('A receber', 'Pa risibi', 'À recevoir'),
  confirm: d('Confirmar', 'Konfirma', 'Confirmer'),
  mark_ready: d('Pronto para o estafeta', 'Prontu pa estafeta', 'Prêt pour le livreur'),
  no_orders: d('Nenhuma encomenda por agora.', 'Ka tene pididu inda.', 'Aucune commande pour l’instant.'),
  to_confirm: d('A confirmar', 'Pa konfirma', 'À confirmer'),
  o_pending: d('Nova', 'Nobu', 'Nouvelle'),
  o_confirmed: d('Confirmada', 'Konfirmadu', 'Confirmée'),
  o_preparing: d('Estafeta atribuído', 'Estafeta ditu', 'Livreur affecté'),
  o_out_for_delivery: d('Em entrega', 'Na intrega', 'En livraison'),
  o_delivered: d('Entregue', 'Intregadu', 'Livrée'),
  o_cancelled: d('Cancelada', 'Kanseladu', 'Annulée'),
  o_returned: d('Devolvida', 'Volvidu', 'Retournée'),
  i_pending: d('Por confirmar', 'Pa konfirma', 'À confirmer'),
  i_confirmed: d('Confirmado', 'Konfirmadu', 'Confirmé'),
  i_ready: d('Pronto', 'Prontu', 'Prêt'),
  i_delivered: d('Entregue', 'Intregadu', 'Livré'),
  i_cancelled: d('Cancelado', 'Kanseladu', 'Annulé'),

  // revenus
  earned: d('Ganho (entregue)', 'Ganhu (intregadu)', 'Gagné (livré)'),
  upcoming: d('A caminho', 'Na kaminhu', 'À venir'),
  commission_note: d('Comissão provisória de 10 %, a confirmar antes do lançamento.', 'Komison provizoriu di 10 %, pa konfirma antis di lansamentu.', 'Commission provisoire de 10 %, à confirmer avant le lancement.'),
  payouts_note: d('Os pagamentos aos vendedores (Orange Money ou numerário) são feitos pela equipa Kumpra.', 'Pagamentu pa bendedoris (Orange Money o dinheru) i ekipa Kumpra ku ta fasi.', 'Les reversements aux vendeurs (Orange Money ou espèces) sont faits par l’équipe Kumpra.'),

  // admin
  pending_shops: d('Lojas por validar', 'Lojas pa valida', 'Boutiques à valider'),
  pending_products: d('Produtos por verificar', 'Produtus pa verifika', 'Produits à vérifier'),
  orders_to_assign: d('Encomendas sem estafeta', 'Pididus sin estafeta', 'Commandes sans livreur'),
  day_title: d('Hoje', 'Aos', 'Aujourd’hui'),
  day_previous: d('← Dia anterior', '← Dia antis', '← Jour précédent'),
  day_next: d('Dia seguinte →', 'Dia siguinti →', 'Jour suivant →'),
  day_today: d('Voltar a hoje', 'Volta pa aos', 'Revenir à aujourd’hui'),
  day_figures: d('Números do dia', 'Numerus di dia', 'Chiffres du jour'),
  d_orders: d('Encomendas', 'Pididus', 'Commandes'),
  d_cancelled: d('{n} cancelada(s)', '{n} kanseladu', '{n} annulée(s)'),
  d_sales: d('Vendas (produtos)', 'Bendas (produtus)', 'Ventes (produits)'),
  d_commission: d('Comissão Kumpra', 'Komison Kumpra', 'Commission Kumpra'),
  d_fees: d('Taxas de entrega', 'Taxa di intrega', 'Frais de livraison'),
  d_delivered: d('Entregas feitas', 'Intregas fetu', 'Livraisons faites'),
  d_failed: d('{n} falhada(s)', '{n} ka bai', '{n} échouée(s)'),
  d_cash: d('Numerário recebido pelos estafetas', 'Dinheru ku estafetas risibi', 'Espèces encaissées par les livreurs'),
  to_handle: d('Por tratar agora', 'Pa trata gosi', 'À traiter maintenant'),
  waiting_seller: d('À espera do vendedor', 'Na spera bendedor', 'En attente du vendeur'),
  on_the_way: d('Entregas em curso', 'Intregas na kursu', 'Livraisons en cours'),
  low_reviews: d('Notas baixas (7 dias)', 'Nota baxu (7 dia)', 'Notes basses (7 jours)'),
  late_title: d('Encomendas atrasadas', 'Pididus atrazadu', 'Commandes en retard'),
  late_none: d('Nenhuma encomenda atrasada.', 'Nin un pididu atrazadu.', 'Aucune commande en retard.'),
  late_seller: d('Vendedor ainda não aceitou', 'Bendedor inda ka aseta', 'Le vendeur n’a pas encore accepté'),
  late_assign: d('Pronta, sem estafeta', 'Prontu, sin estafeta', 'Prête, sans livreur'),
  late_delivery: d('Recolhida, ainda não entregue', 'Rikolidu, inda ka intrega', 'Récupérée, pas encore livrée'),
  late_since: d('há {t}', 'ten {t}', 'depuis {t}'),
  week_title: d('Últimos 7 dias', 'Ultimu 7 dia', '7 derniers jours'),
  week_orders: d('{n} enc.', '{n} pid.', '{n} cmd'),
  cash_pending: d('Numerário por receber', 'Dinheru pa risibi', 'Espèces à récupérer'),
  reviews_title: d('Avaliações dos clientes', 'Avaliason di klientis', 'Avis des clients'),
  reviews_low_only: d('Só notas baixas (1–2)', 'Son nota baxu (1–2)', 'Seulement les notes basses (1–2)'),
  reviews_all: d('Todas', 'Tudu', 'Tous'),
  review_hidden: d('Escondida', 'Skondidu', 'Masqué'),
  hide: d('Esconder', 'Skondi', 'Masquer'),
  publish: d('Voltar a mostrar', 'Torna mostra', 'Republier'),
  approve: d('Aprovar', 'Aprova', 'Valider'),
  reject: d('Recusar', 'Rekuza', 'Refuser'),
  suspend: d('Suspender', 'Suspendi', 'Suspendre'),
  owner: d('Responsável', 'Dunu', 'Responsable'),
  all: d('Todas', 'Tudu', 'Toutes'),
  customer: d('Cliente', 'Klienti', 'Client'),
  address: d('Entrega', 'Intrega', 'Livraison'),
  assign: d('Atribuir', 'Da', 'Affecter'),
  choose_courier: d('Escolher estafeta', 'Kudji estafeta', 'Choisir un livreur'),
  cancel_order: d('Cancelar', 'Kansela', 'Annuler'),
  courier: d('Estafeta', 'Estafeta', 'Livreur'),
  new_courier: d('Novo estafeta', 'Estafeta nobu', 'Nouveau livreur'),
  active_deliveries: d('Entregas em curso', 'Intregas na kursu', 'Courses en cours'),
  cash_in_hand: d('Numerário com ele', 'Dinheru ku el', 'Espèces détenues'),
  add: d('Adicionar', 'Djunta', 'Ajouter'),
  expected: d('Esperado', 'Speradu', 'Attendu'),
  collected: d('Recebido', 'Risibidu', 'Encaissé'),
  difference: d('Diferença', 'Diferensa', 'Écart'),
  reconcile: d('Numerário entregue', 'Dinheru intregadu', 'Espèces remises'),
  nothing_here: d('Nada por tratar.', 'Nada pa trata.', 'Rien à traiter.'),
  see: d('Ver', 'Odja', 'Voir'),
  language: d('Língua', 'Lingu', 'Langue'),
  error: d('Erro', 'Eru', 'Erreur'),
} satisfies Record<string, Entry>;

export type BoKey = keyof typeof dict;

export function tb(locale: string, key: BoKey): string {
  const entry: Entry = dict[key];
  return entry[locale as Locale] ?? entry.pt;
}

/** Texte avec valeurs : tf(l, 'd_cancelled', { n: 2 }) → « 2 cancelada(s) ». */
export function tf(locale: string, key: BoKey, params: Record<string, string | number>): string {
  return tb(locale, key).replace(/\{(\w+)\}/g, (all, name: string) => (name in params ? String(params[name]) : all));
}

/** Libellé suivi de deux-points, avec l'espace insécable du français. */
export function tl(locale: string, key: BoKey): string {
  return tb(locale, key) + (locale === 'fr' ? '\u00A0:' : ':');
}
