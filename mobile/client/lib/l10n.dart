/// Textes de l'app en portugais (référence), kriol (à faire relire) et français.
class S {
  S(this.locale);

  final String locale;

  static const locales = ['pt', 'kea', 'fr'];
  static const localeNames = {'pt': 'Português', 'kea': 'Kriol', 'fr': 'Français'};

  static const _t = <String, Map<String, String>>{
    'login_title': {'pt': 'Entrar com o seu número', 'kea': 'Entra ku bu numeru', 'fr': 'Se connecter avec son numéro'},
    'login_note': {
      'pt': 'Para confirmar a encomenda, enviamos um código por WhatsApp ou SMS. Sem palavra-passe.',
      'kea': 'Pa konfirma ingomenda, no ta manda un kodigu pa WhatsApp o SMS. Sin palavra-pasi.',
      'fr': 'Pour confirmer la commande, nous envoyons un code par WhatsApp ou SMS. Sans mot de passe.',
    },
    'send_code': {'pt': 'Receber código', 'kea': 'Risibi kodigu', 'fr': 'Recevoir le code'},
    'code': {'pt': 'Código', 'kea': 'Kodigu', 'fr': 'Code'},
    'code_sent_whatsapp': {'pt': 'Código enviado por WhatsApp para', 'kea': 'Kodigu manda ja pa WhatsApp pa', 'fr': 'Code envoyé par WhatsApp au'},
    'code_sent_sms': {'pt': 'Código enviado por SMS para', 'kea': 'Kodigu manda ja pa SMS pa', 'fr': 'Code envoyé par SMS au'},
    'your_name': {'pt': 'O seu nome (opcional)', 'kea': 'Bu nomi (si bu misti)', 'fr': 'Votre nom (facultatif)'},
    'enter': {'pt': 'Entrar', 'kea': 'Entra', 'fr': 'Se connecter'},
    'change_number': {'pt': 'Mudar número', 'kea': 'Muda numeru', 'fr': 'Changer de numéro'},
    'demo_code': {'pt': 'Demonstração: código 123456.', 'kea': 'Demonstrason: kodigu 123456.', 'fr': 'Démonstration : code 123456.'},
    'invalid_phone': {'pt': 'Número inválido. Ex.: 955 12 34 56', 'kea': 'Numeru ka sta bon. Ezemplu: 955 12 34 56', 'fr': 'Numéro invalide. Ex. : 955 12 34 56'},
    'invalid_code': {'pt': 'Código errado.', 'kea': 'Kodigu eradu.', 'fr': 'Code incorrect.'},
    'network': {'pt': 'Sem rede. Tente de novo, a encomenda não será duplicada.', 'kea': 'Ka tene rede. Tenta utru bias, ingomenda ka na dobra.', 'fr': 'Pas de réseau. Réessayez, la commande ne sera pas dupliquée.'},
    'sign_in': {'pt': 'Entrar', 'kea': 'Entra', 'fr': 'Se connecter'},
    'sign_out': {'pt': 'Sair', 'kea': 'Sai', 'fr': 'Se déconnecter'},
    'signed_in_as': {'pt': 'Ligado como', 'kea': 'Entra suma', 'fr': 'Connecté en tant que'},
    'pay_om_title': {'pt': 'Falta pagar com Orange Money', 'kea': 'Falta paga ku Orange Money', 'fr': 'Reste à payer avec Orange Money'},
    'pay_om_note': {
      'pt': 'Abra a página Orange Money e confirme com o seu código secreto. Sem pagamento em 30 minutos, a encomenda é cancelada.',
      'kea': 'Abri pajina Orange Money i konfirma ku bu kodigu sekretu. Si bu ka paga na 30 minutu, ingomenda ta kansela.',
      'fr': 'Ouvrez la page Orange Money et confirmez avec votre code secret. Sans paiement sous 30 minutes, la commande est annulée.',
    },
    'pay_om_button': {'pt': 'Pagar com Orange Money', 'kea': 'Paga ku Orange Money', 'fr': 'Payer avec Orange Money'},
    'pay_check': {'pt': 'Já paguei, verificar', 'kea': 'N paga ja, djubi', 'fr': 'J\'ai payé, vérifier'},
    'pay_still_pending': {'pt': 'Ainda não recebemos o pagamento.', 'kea': 'No inda ka risibi pagamentu.', 'fr': 'Nous n\'avons pas encore reçu le paiement.'},
    'pay_ok': {'pt': 'Pagamento recebido. Os vendedores vão preparar a encomenda.', 'kea': 'Pagamentu risibidu. Bendedoris na prepara ingomenda.', 'fr': 'Paiement reçu. Les vendeurs vont préparer la commande.'},
    'pay_failed': {'pt': 'Pagamento não feito. A encomenda foi cancelada.', 'kea': 'Pagamentu ka fasi. Ingomenda kansela.', 'fr': 'Paiement non effectué. La commande a été annulée.'},
    'om_sim_title': {'pt': 'Orange Money (simulação)', 'kea': 'Orange Money (simulason)', 'fr': 'Orange Money (simulation)'},
    'om_pay': {'pt': 'Pagar', 'kea': 'Paga', 'fr': 'Payer'},
    'om_refuse': {'pt': 'Recusar', 'kea': 'Nega', 'fr': 'Refuser'},
    'paid_online': {'pt': 'Pago com Orange Money', 'kea': 'Pagadu ku Orange Money', 'fr': 'Payé avec Orange Money'},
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

  /// Message d'erreur : code connu traduit, sinon le texte (déjà traduit) du serveur.
  String error(Object e) {
    final key = e.toString();
    return _t.containsKey(key) ? t(key) : key;
  }
}
