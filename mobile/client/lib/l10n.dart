/// Textes de l'app en portugais (référence), kriol (à faire relire) et français.
class S {
  S(this.locale);

  final String locale;

  static const locales = ['pt', 'kea', 'fr'];
  static const localeNames = {'pt': 'Português', 'kea': 'Kriol', 'fr': 'Français'};

  static const _t = <String, Map<String, String>>{
    'search': {'pt': 'Procurar produtos', 'kea': 'Buska produtus', 'fr': 'Rechercher des produits'},
    'verified_sellers': {'pt': 'Vendedores verificados', 'kea': 'Bendedoris verifikadu', 'fr': 'Vendeurs vérifiés'},
    'pay_on_delivery': {'pt': 'Paga na entrega', 'kea': 'Paga na intrega', 'fr': 'Payez à la livraison'},
    'offline': {
      'pt': 'Sem rede. Estamos a mostrar os produtos guardados no telemóvel.',
      'kea': 'Ka tene rede. No sta mostra produtus ku guardadu na telefoni.',
      'fr': 'Pas de réseau. Nous affichons les produits enregistrés sur le téléphone.',
    },
    'best_sellers': {'pt': 'Mais vendidos em Bissau', 'kea': 'Ku mas bindi na Bisau', 'fr': 'Meilleures ventes à Bissau'},
    'see_all': {'pt': 'Ver tudo', 'kea': 'Odja tudu', 'fr': 'Tout voir'},
    'home': {'pt': 'Início', 'kea': 'Kumsada', 'fr': 'Accueil'},
    'categories': {'pt': 'Categorias', 'kea': 'Kategorias', 'fr': 'Catégories'},
    'cart': {'pt': 'Carrinho', 'kea': 'Karinhu', 'fr': 'Panier'},
    'account': {'pt': 'Conta', 'kea': 'Konta', 'fr': 'Compte'},
    'real_photo': {'pt': 'Foto real do vendedor', 'kea': 'Fotu di bendedor', 'fr': 'Vraie photo du vendeur'},
    'verified': {'pt': 'Verificado', 'kea': 'Verifikadu', 'fr': 'Vérifié'},
    'reviews': {'pt': 'avaliações', 'kea': 'avaliason', 'fr': 'avis'},
    'sales': {'pt': 'vendas', 'kea': 'bindas', 'fr': 'ventes'},
    'delivery_bissau': {'pt': 'Entrega em Bissau', 'kea': 'Intrega na Bisau', 'fr': 'Livraison à Bissau'},
    'delivery_note': {
      'pt': 'Chega amanhã. Paga na entrega ou com Orange Money.',
      'kea': 'I ta tchiga amanhan. Paga na intrega o ku Orange Money.',
      'fr': 'Arrive demain. Payez à la livraison ou avec Orange Money.',
    },
    'add_to_cart': {'pt': 'Adicionar ao carrinho', 'kea': 'Pui na karinhu', 'fr': 'Ajouter au panier'},
    'ask_whatsapp': {'pt': 'Perguntar no WhatsApp', 'kea': 'Punta na WhatsApp', 'fr': 'Demander sur WhatsApp'},
    'added': {'pt': 'Adicionado ao carrinho', 'kea': 'Pui ja na karinhu', 'fr': 'Ajouté au panier'},
    'out_of_stock': {'pt': 'Esgotado', 'kea': 'Kaba ja', 'fr': 'Épuisé'},
    'cart_empty': {'pt': 'O seu carrinho está vazio.', 'kea': 'Bu karinhu sta limpu.', 'fr': 'Votre panier est vide.'},
    'see_products': {'pt': 'Ver produtos', 'kea': 'Odja produtus', 'fr': 'Voir les produits'},
    'multi_seller_note': {
      'pt': 'vendedores: o estafeta recolhe tudo e entrega de uma vez.',
      'kea': 'bendedoris: intregador ta toma tudu i intrega un bias son.',
      'fr': 'vendeurs : le livreur récupère tout et livre en une fois.',
    },
    'products': {'pt': 'Produtos', 'kea': 'Produtus', 'fr': 'Produits'},
    'delivery': {'pt': 'Entrega', 'kea': 'Intrega', 'fr': 'Livraison'},
    'total': {'pt': 'Total', 'kea': 'Total', 'fr': 'Total'},
    'choose_place': {'pt': 'Escolher local de entrega', 'kea': 'Kudji lugar di intrega', 'fr': 'Choisir le lieu de livraison'},
    'where_deliver': {'pt': 'Onde entregamos?', 'kea': 'Undi ku no ta intrega?', 'fr': 'Où livrons-nous ?'},
    'step_delivery': {'pt': '1. Entrega', 'kea': '1. Intrega', 'fr': '1. Livraison'},
    'step_payment': {'pt': '2. Pagamento', 'kea': '2. Pagamentu', 'fr': '2. Paiement'},
    'step_confirm': {'pt': '3. Confirmar', 'kea': '3. Konfirma', 'fr': '3. Confirmer'},
    'use_location': {'pt': 'Usar a minha localização', 'kea': 'Usa nha lokalizason', 'fr': 'Utiliser ma position'},
    'move_map': {'pt': 'Toque no mapa para pôr o pino no sítio certo.', 'kea': 'Toka na mapa pa pui pinu na lugar sertu.', 'fr': 'Touchez la carte pour placer l\'épingle au bon endroit.'},
    'neighborhood': {'pt': 'Bairro', 'kea': 'Bairu', 'fr': 'Quartier'},
    'landmark': {'pt': 'Ponto de referência', 'kea': 'Ponta di referensia', 'fr': 'Point de repère'},
    'landmark_hint': {'pt': 'Ex.: perto da mesquita, portão azul', 'kea': 'Ezemplu: pertu di mesquita, portón azul', 'fr': 'Ex. : près de la mosquée, portail bleu'},
    'landmark_required': {'pt': 'Descreva um ponto de referência.', 'kea': 'Skrebi un ponta di referensia.', 'fr': 'Décrivez un point de repère.'},
    'phone': {'pt': 'Telefone', 'kea': 'Telefoni', 'fr': 'Téléphone'},
    'has_whatsapp': {'pt': 'Este número tem WhatsApp', 'kea': 'Es numeru tene WhatsApp', 'fr': 'Ce numéro a WhatsApp'},
    'confirm_place': {'pt': 'Confirmar local', 'kea': 'Konfirma lugar', 'fr': 'Confirmer le lieu'},
    'how_pay': {'pt': 'Como quer pagar?', 'kea': 'Kuma ku bu misti paga?', 'fr': 'Comment voulez-vous payer ?'},
    'cash': {'pt': 'Dinheiro na entrega', 'kea': 'Diñeru na intrega', 'fr': 'Espèces à la livraison'},
    'cash_note': {'pt': 'Só paga quando receber e verificar o produto.', 'kea': 'Bu ta paga son ora ku bu risibi i bu djubi produtu.', 'fr': 'Vous payez seulement après avoir reçu et vérifié le produit.'},
    'orange_note': {'pt': 'Recebe um pedido de pagamento no seu telemóvel.', 'kea': 'Bu ta risibi un pididu di pagamentu na bu telefoni.', 'fr': 'Vous recevez une demande de paiement sur votre téléphone.'},
    'soon': {'pt': 'Em breve', 'kea': 'Dja dja', 'fr': 'Bientôt'},
    'deliver_at': {'pt': 'Entregar em', 'kea': 'Intrega na', 'fr': 'Livrer à'},
    'arrives': {'pt': 'Chega', 'kea': 'I ta tchiga', 'fr': 'Arrive'},
    'tomorrow': {'pt': 'amanhã', 'kea': 'amanhan', 'fr': 'demain'},
    'total_pay': {'pt': 'Total a pagar', 'kea': 'Total pa paga', 'fr': 'Total à payer'},
    'confirmation_note': {'pt': 'Vai receber a confirmação por SMS e WhatsApp.', 'kea': 'Bu na risibi konfirmason pa SMS ku WhatsApp.', 'fr': 'Vous recevrez la confirmation par SMS et WhatsApp.'},
    'confirm_order': {'pt': 'Confirmar encomenda', 'kea': 'Konfirma ingomenda', 'fr': 'Confirmer la commande'},
    'order_placed': {'pt': 'Encomenda registada!', 'kea': 'Ingomenda rejistadu!', 'fr': 'Commande enregistrée !'},
    'order_ref': {'pt': 'Referência', 'kea': 'Referensia', 'fr': 'Référence'},
    'order_next': {
      'pt': 'Os vendedores vão confirmar. Enviamos um SMS quando o estafeta sair. Paga na entrega:',
      'kea': 'Bendedoris na konfirma. No na manda SMS ora ku intregador sai. Bu ta paga na intrega:',
      'fr': 'Les vendeurs vont confirmer. Nous envoyons un SMS quand le livreur part. À payer à la livraison :',
    },
    'back_home': {'pt': 'Voltar ao início', 'kea': 'Volta pa kumsada', 'fr': 'Retour à l\'accueil'},
    'language': {'pt': 'Língua', 'kea': 'Lingua', 'fr': 'Langue'},
    'demo_mode': {
      'pt': 'Modo demonstração: produtos de exemplo, nenhuma encomenda é enviada.',
      'kea': 'Modu demonstrason: produtus di ezemplu, nenhun ingomenda ka ta manda.',
      'fr': 'Mode démonstration : produits d\'exemple, aucune commande n\'est envoyée.',
    },
    'simulate_offline': {'pt': 'Simular sem rede', 'kea': 'Simula sin rede', 'fr': 'Simuler sans réseau'},
    'my_orders': {'pt': 'As minhas encomendas', 'kea': 'Nha ingomendas', 'fr': 'Mes commandes'},
    'no_orders': {'pt': 'Ainda não fez encomendas.', 'kea': 'Bu inda ka fasi ingomenda.', 'fr': 'Aucune commande pour l\'instant.'},
    'no_results': {'pt': 'Nenhum produto encontrado.', 'kea': 'Ka atcha nenhun produtu.', 'fr': 'Aucun produit trouvé.'},
  };

  String t(String key) => _t[key]?[locale] ?? _t[key]?['pt'] ?? key;
}
