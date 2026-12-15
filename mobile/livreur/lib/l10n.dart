/// Textes de l'app livreur : portugais (référence), kriol (à faire relire) et français.
class S {
  S(this.locale);

  final String locale;

  static const locales = ['pt', 'kea', 'fr'];
  static const localeNames = {'pt': 'Português', 'kea': 'Kriol', 'fr': 'Français'};

  static const _t = <String, Map<String, String>>{
    'courier_app': {'pt': 'Estafeta', 'kea': 'Intregador', 'fr': 'Livreur'},
    'login_title': {'pt': 'Entrar como estafeta', 'kea': 'Entra suma intregador', 'fr': 'Se connecter comme livreur'},
    'login_note': {
      'pt': 'Use o número registado pela Kumpra. Enviamos um código por WhatsApp ou SMS.',
      'kea': 'Usa numeru ku Kumpra rejista. No ta manda un kodigu pa WhatsApp o SMS.',
      'fr': 'Utilisez le numéro enregistré par Kumpra. Nous envoyons un code par WhatsApp ou SMS.',
    },
    'login_password_note': {
      'pt': 'Use o número registado pela Kumpra (ou o seu e-mail) e a palavra-passe dada pela equipa.',
      'kea': 'Usa numeru ku Kumpra rejista (o bu e-mail) ku palavra-pasi ku ekipa da bu.',
      'fr': 'Utilisez le numéro enregistré par Kumpra (ou votre e-mail) et le mot de passe donné par l\'équipe.',
    },
    'login_id': {'pt': 'Telefone ou e-mail', 'kea': 'Telefoni o e-mail', 'fr': 'Téléphone ou e-mail'},
    'password': {'pt': 'Palavra-passe', 'kea': 'Palavra-pasi', 'fr': 'Mot de passe'},
    'login_failed': {'pt': 'Número, e-mail ou palavra-passe errados.', 'kea': 'Numeru, e-mail o palavra-pasi eradu.', 'fr': 'Numéro, e-mail ou mot de passe incorrect.'},
    'login_with_code': {'pt': 'Entrar com código SMS', 'kea': 'Entra ku kodigu SMS', 'fr': 'Se connecter avec un code SMS'},
    'login_with_password': {'pt': 'Entrar com palavra-passe', 'kea': 'Entra ku palavra-pasi', 'fr': 'Se connecter avec un mot de passe'},
    'demo_password': {
      'pt': 'Demonstração: qualquer número de 9 algarismos e a palavra-passe kumpra123.',
      'kea': 'Demonstrason: kualker numeru di 9 algarismu ku palavra-pasi kumpra123.',
      'fr': 'Démonstration : n\'importe quel numéro à 9 chiffres et le mot de passe kumpra123.',
    },
    'change_password': {'pt': 'Mudar palavra-passe', 'kea': 'Muda palavra-pasi', 'fr': 'Changer le mot de passe'},
    'current_password': {'pt': 'Palavra-passe atual', 'kea': 'Palavra-pasi di gosi', 'fr': 'Mot de passe actuel'},
    'new_password': {'pt': 'Nova palavra-passe (8 caracteres ou mais)', 'kea': 'Palavra-pasi nobu (8 letra o mas)', 'fr': 'Nouveau mot de passe (8 caractères ou plus)'},
    'password_confirm': {'pt': 'Repetir a palavra-passe', 'kea': 'Ripiti palavra-pasi', 'fr': 'Répéter le mot de passe'},
    'password_short': {'pt': 'A palavra-passe precisa de pelo menos 8 caracteres.', 'kea': 'Palavra-pasi mesti tene pelomenu 8 letra.', 'fr': 'Le mot de passe doit faire au moins 8 caractères.'},
    'password_mismatch': {'pt': 'As palavras-passe não são iguais.', 'kea': 'Palavra-pasi ka iguali.', 'fr': 'Les mots de passe ne correspondent pas.'},
    'password_wrong': {'pt': 'Palavra-passe atual errada.', 'kea': 'Palavra-pasi di gosi eradu.', 'fr': 'Mot de passe actuel incorrect.'},
    'password_changed': {'pt': 'Palavra-passe alterada.', 'kea': 'Palavra-pasi muda ja.', 'fr': 'Mot de passe modifié.'},
    'save_action': {'pt': 'Guardar', 'kea': 'Guarda', 'fr': 'Enregistrer'},
    'phone': {'pt': 'Telefone', 'kea': 'Telefoni', 'fr': 'Téléphone'},
    'send_code': {'pt': 'Receber código', 'kea': 'Risibi kodigu', 'fr': 'Recevoir le code'},
    'code': {'pt': 'Código', 'kea': 'Kodigu', 'fr': 'Code'},
    'code_sent_whatsapp': {'pt': 'Código enviado por WhatsApp para', 'kea': 'Kodigu manda ja pa WhatsApp pa', 'fr': 'Code envoyé par WhatsApp au'},
    'code_sent_sms': {'pt': 'Código enviado por SMS para', 'kea': 'Kodigu manda ja pa SMS pa', 'fr': 'Code envoyé par SMS au'},
    'enter': {'pt': 'Entrar', 'kea': 'Entra', 'fr': 'Se connecter'},
    'change_number': {'pt': 'Mudar número', 'kea': 'Muda numeru', 'fr': 'Changer de numéro'},
    'demo_hint': {
      'pt': 'Demonstração: qualquer número de 9 algarismos e o código 123456.',
      'kea': 'Demonstrason: kualker numeru di 9 algarismu ku kodigu 123456.',
      'fr': 'Démonstration : n\'importe quel numéro à 9 chiffres et le code 123456.',
    },
    'invalid_phone': {'pt': 'Número inválido. Ex.: 955 12 34 56', 'kea': 'Numeru ka sta bon. Ezemplu: 955 12 34 56', 'fr': 'Numéro invalide. Ex. : 955 12 34 56'},
    'invalid_code': {'pt': 'Código errado.', 'kea': 'Kodigu eradu.', 'fr': 'Code incorrect.'},
    'not_courier': {
      'pt': 'Este número não é de um estafeta. Fale com a Kumpra.',
      'kea': 'Es numeru ka di intregador. Papia ku Kumpra.',
      'fr': 'Ce numéro n\'est pas celui d\'un livreur. Contactez Kumpra.',
    },
    'network': {'pt': 'Sem rede. Tente de novo.', 'kea': 'Ka tene rede. Tenta utru bias.', 'fr': 'Pas de réseau. Réessayez.'},
    'invalid_transition': {'pt': 'Esta entrega já mudou de estado.', 'kea': 'Es intrega muda ja di stadu.', 'fr': 'Cette livraison a déjà changé d\'état.'},
    'not_found': {'pt': 'Entrega não encontrada.', 'kea': 'Ka atcha es intrega.', 'fr': 'Livraison introuvable.'},
    'retry': {'pt': 'Tentar de novo', 'kea': 'Tenta utru bias', 'fr': 'Réessayer'},
    'tab_route': {'pt': 'Entregas', 'kea': 'Intregas', 'fr': 'Courses'},
    'tab_history': {'pt': 'Histórico', 'kea': 'Stória', 'fr': 'Historique'},
    'tab_cash': {'pt': 'Caixa', 'kea': 'Kaxa', 'fr': 'Caisse'},
    'hello': {'pt': 'Olá', 'kea': 'Kuma ku bu sta', 'fr': 'Bonjour'},
    'today_count_one': {'pt': 'entrega por fazer', 'kea': 'intrega pa fasi', 'fr': 'livraison à faire'},
    'today_count': {'pt': 'entregas por fazer', 'kea': 'intregas pa fasi', 'fr': 'livraisons à faire'},
    'to_collect_total': {'pt': 'a cobrar hoje', 'kea': 'pa kobra aos', 'fr': 'à encaisser aujourd\'hui'},
    'no_deliveries': {'pt': 'Nenhuma entrega atribuída. Puxe para atualizar.', 'kea': 'Nenhun intrega. Puxa pa atualiza.', 'fr': 'Aucune livraison assignée. Tirez pour actualiser.'},
    'no_history': {'pt': 'Ainda não há entregas terminadas.', 'kea': 'Inda ka tene intrega kaba.', 'fr': 'Pas encore de livraison terminée.'},
    'st_assigned': {'pt': 'Por recolher', 'kea': 'Pa toma', 'fr': 'À récupérer'},
    'st_picked_up': {'pt': 'A caminho', 'kea': 'Na kaminhu', 'fr': 'En route'},
    'st_delivered': {'pt': 'Entregue', 'kea': 'Intregadu', 'fr': 'Livrée'},
    'st_failed': {'pt': 'Não entregue', 'kea': 'Ka intrega', 'fr': 'Non livrée'},
    'st_pending': {'pt': 'Em espera', 'kea': 'Na spera', 'fr': 'En attente'},
    'to_collect': {'pt': 'A cobrar', 'kea': 'Pa kobra', 'fr': 'À encaisser'},
    'already_paid': {'pt': 'Já pago (nada a cobrar)', 'kea': 'Paga ja (nada pa kobra)', 'fr': 'Déjà payé (rien à encaisser)'},
    'items': {'pt': 'artigos', 'kea': 'kusas', 'fr': 'articles'},
    'item': {'pt': 'artigo', 'kea': 'kusa', 'fr': 'article'},
    'shop': {'pt': 'loja', 'kea': 'loja', 'fr': 'boutique'},
    'shops': {'pt': 'lojas', 'kea': 'lojas', 'fr': 'boutiques'},
    'customer': {'pt': 'Cliente', 'kea': 'Kliente', 'fr': 'Client'},
    'call': {'pt': 'Ligar', 'kea': 'Tchoma', 'fr': 'Appeler'},
    'whatsapp': {'pt': 'WhatsApp', 'kea': 'WhatsApp', 'fr': 'WhatsApp'},
    'destination': {'pt': 'Local de entrega', 'kea': 'Lugar di intrega', 'fr': 'Lieu de livraison'},
    'landmark': {'pt': 'Ponto de referência', 'kea': 'Ponta di referensia', 'fr': 'Point de repère'},
    'navigate': {'pt': 'Abrir no mapa', 'kea': 'Abri na mapa', 'fr': 'Ouvrir la carte'},
    'pickups': {'pt': 'Recolher nas lojas', 'kea': 'Toma na lojas', 'fr': 'À récupérer en boutique'},
    'notes': {'pt': 'Nota do cliente', 'kea': 'Nota di kliente', 'fr': 'Note du client'},
    'picked_all': {'pt': 'Recolhi tudo', 'kea': 'N toma tudu', 'fr': 'J\'ai tout récupéré'},
    'mark_delivered': {'pt': 'Entregue ao cliente', 'kea': 'Intrega ja kliente', 'fr': 'Remis au client'},
    'mark_failed': {'pt': 'Não consegui entregar', 'kea': 'N ka konsigi intrega', 'fr': 'Je n\'ai pas pu livrer'},
    'cash_received': {'pt': 'Dinheiro recebido (FCFA)', 'kea': 'Diñeru ku bu risibi (FCFA)', 'fr': 'Argent reçu (FCFA)'},
    'cash_expected': {'pt': 'Valor esperado', 'kea': 'Balor ku no ta spera', 'fr': 'Montant attendu'},
    'cash_checked': {'pt': 'Verifiquei o valor com o cliente', 'kea': 'N konfirma balor ku kliente', 'fr': 'J\'ai vérifié le montant avec le client'},
    'cash_count_hint': {'pt': 'Conte o dinheiro e escreva o valor recebido.', 'kea': 'Konta diñeru i skirbi balor ku bu risibi.', 'fr': 'Comptez l\'argent et saisissez le montant reçu.'},
    'cash_differs': {
      'pt': 'O valor é diferente do esperado. Confirme com o cliente antes de continuar.',
      'kea': 'Balor ka igual ku kil ku no ta spera. Konfirma ku kliente antis di kontinua.',
      'fr': 'Le montant diffère de celui attendu. Vérifiez avec le client avant de continuer.',
    },
    'prepaid_hint': {
      'pt': 'O cliente já pagou. Não receba dinheiro: entregue a encomenda e confirme.',
      'kea': 'Kliente dja paga. Ka bu risibi dinheru: intrega kumanda i konfirma.',
      'fr': 'Le client a déjà payé. Ne prenez pas d\'argent : remettez la commande et confirmez.',
    },
    'delivery_code': {'pt': 'Código do cliente', 'kea': 'Kodigu di kliente', 'fr': 'Code du client'},
    'delivery_code_hint': {
      'pt': 'Peça ao cliente o código de 4 algarismos (SMS ou app).',
      'kea': 'Pidi kliente kodigu di 4 numeru (SMS o app).',
      'fr': 'Demandez au client son code à 4 chiffres (SMS ou app).',
    },
    'delivery_no_code': {'pt': 'O cliente não tem o código', 'kea': 'Kliente ka tene kodigu', 'fr': "Le client n'a pas le code"},
    'code_ok': {'pt': 'Código do cliente confirmado', 'kea': 'Kodigu di kliente konfirmadu', 'fr': 'Code du client confirmé'},
    'code_wrong': {'pt': 'Código errado: a Kumpra vai verificar', 'kea': 'Kodigu eradu: Kumpra na verifika', 'fr': 'Code incorrect : Kumpra va vérifier'},
    'code_none': {'pt': 'Entregue sem código', 'kea': 'Intregadu sin kodigu', 'fr': 'Livrée sans code'},
    'confirm_delivery': {'pt': 'Confirmar entrega', 'kea': 'Konfirma intrega', 'fr': 'Confirmer la livraison'},
    'confirm': {'pt': 'Confirmar', 'kea': 'Konfirma', 'fr': 'Confirmer'},
    'cancel': {'pt': 'Cancelar', 'kea': 'Kansela', 'fr': 'Annuler'},
    'reason': {'pt': 'Motivo', 'kea': 'Motivu', 'fr': 'Motif'},
    'r_absent': {'pt': 'Cliente ausente', 'kea': 'Kliente ka sta', 'fr': 'Client absent'},
    'r_unreachable': {'pt': 'Telefone não atende', 'kea': 'Telefoni ka ta toka', 'fr': 'Le téléphone ne répond pas'},
    'r_refused': {'pt': 'Cliente recusou o produto', 'kea': 'Kliente nega produtu', 'fr': 'Le client a refusé le produit'},
    'r_address': {'pt': 'Local não encontrado', 'kea': 'Ka atcha lugar', 'fr': 'Lieu introuvable'},
    'r_other': {'pt': 'Outro motivo', 'kea': 'Utru motivu', 'fr': 'Autre motif'},
    'reason_hint': {'pt': 'Explique em poucas palavras', 'kea': 'Splika ku poku palavra', 'fr': 'Expliquez en quelques mots'},
    'done_picked': {'pt': 'Recolha registada. Boa viagem!', 'kea': 'Toma rejistadu. Bon biaji!', 'fr': 'Récupération enregistrée. Bonne route !'},
    'done_delivered': {'pt': 'Entrega registada. Obrigado!', 'kea': 'Intrega rejistadu. Obrigadu!', 'fr': 'Livraison enregistrée. Merci !'},
    'done_failed': {'pt': 'Falha registada. A Kumpra vai reagendar.', 'kea': 'Falha rejistadu. Kumpra na marka utru dia.', 'fr': 'Échec enregistré. Kumpra va reprogrammer.'},
    'collected': {'pt': 'Recebido', 'kea': 'Risibidu', 'fr': 'Encaissé'},
    'handed_over': {'pt': 'entregue à Kumpra', 'kea': 'intrega ja Kumpra', 'fr': 'remis à Kumpra'},
    'cash_in_hand': {'pt': 'Dinheiro em mão', 'kea': 'Diñeru na mon', 'fr': 'Argent en main'},
    'cash_hand_note': {
      'pt': 'Entregue este valor na Kumpra no fim do dia. A Kumpra confirma a receção.',
      'kea': 'Intrega es balor na Kumpra na fin di dia. Kumpra ta konfirma.',
      'fr': 'Remettez ce montant à Kumpra en fin de journée. Kumpra confirme la réception.',
    },
    'deliveries_unreconciled_one': {'pt': 'entrega por acertar', 'kea': 'intrega pa diskonta', 'fr': 'livraison à solder'},
    'deliveries_unreconciled': {'pt': 'entregas por acertar', 'kea': 'intregas pa diskonta', 'fr': 'livraisons à solder'},
    'language': {'pt': 'Língua', 'kea': 'Lingua', 'fr': 'Langue'},
    'theme': {'pt': 'Tema', 'kea': 'Tema', 'fr': 'Thème'},
    'theme_pick': {'pt': 'Escolha o tema da app', 'kea': 'Skodji tema di app', 'fr': "Choisissez le thème de l'app"},
    'theme_kumpra': {'pt': 'Clássico', 'kea': 'Klásiku', 'fr': 'Classique'},
    'theme_oceano': {'pt': 'Oceano', 'kea': 'Oseanu', 'fr': 'Océan'},
    'theme_por-do-sol': {'pt': 'Pôr do sol', 'kea': 'Sol na kai', 'fr': 'Coucher de soleil'},
    'theme_hibisco': {'pt': 'Hibisco', 'kea': 'Ibisku', 'fr': 'Hibiscus'},
    'theme_violeta': {'pt': 'Violeta', 'kea': 'Violeta', 'fr': 'Violette'},
    'theme_noite': {'pt': 'Noite (escuro)', 'kea': 'Noti (sukuru)', 'fr': 'Nuit (sombre)'},
    'logout': {'pt': 'Sair', 'kea': 'Sai', 'fr': 'Se déconnecter'},
    'offline_banner': {
      'pt': 'Sem rede: está a ver os dados guardados no telefone.',
      'kea': 'Ka tene rede: bu sta odja dadus ku guardadu na telefoni.',
      'fr': 'Pas de réseau : vous voyez les données gardées sur le téléphone.',
    },
    'pending_one': {'pt': 'ação por enviar', 'kea': 'akson pa manda', 'fr': 'action à envoyer'},
    'pending_many': {'pt': 'ações por enviar', 'kea': 'akson pa manda', 'fr': 'actions à envoyer'},
    'pending_hint': {
      'pt': 'Serão enviadas sozinhas quando houver rede.',
      'kea': 'E na manda so el ora ku rede bin.',
      'fr': 'Elles partiront seules dès que le réseau revient.',
    },
    'send_now': {'pt': 'Enviar agora', 'kea': 'Manda gosi', 'fr': 'Envoyer maintenant'},
    'saved_offline': {
      'pt': 'Sem rede: guardado no telefone, será enviado depois.',
      'kea': 'Ka tene rede: guardadu na telefoni, i na manda dipus.',
      'fr': 'Pas de réseau : gardé sur le téléphone, envoyé plus tard.',
    },
    'actions_rejected': {
      'pt': 'Algumas ações já não eram possíveis (entrega já feita ou retirada). A lista mostra o estado atual.',
      'kea': 'Algun akson ka pudi ba (intrega dja fasidu o tiradu). Lista ta mostra kuma ki sta gosi.',
      'fr': 'Certaines actions n\'étaient plus possibles (course déjà faite ou retirée). La liste montre l\'état actuel.',
    },
    'pending_logout': {
      'pt': 'Há ações por enviar. Ligue-se à rede antes de sair, senão perdem-se.',
      'kea': 'Ten akson pa manda. Liga na rede antes di sai, sinon e ta perdi.',
      'fr': 'Des actions attendent l\'envoi. Retrouvez du réseau avant de vous déconnecter, sinon elles seraient perdues.',
    },
    'ok': {'pt': 'OK', 'kea': 'OK', 'fr': 'OK'},
    'simulate_offline': {'pt': 'Simular sem rede', 'kea': 'Fasi suma ka tene rede', 'fr': 'Simuler l\'absence de réseau'},
    'demo_mode': {
      'pt': 'Modo demonstração: entregas de exemplo, nada é enviado.',
      'kea': 'Modu demonstrason: intregas di ezemplu, nada ka ta manda.',
      'fr': 'Mode démonstration : livraisons d\'exemple, rien n\'est envoyé.',
    },
  };

  String t(String key) => _t[key]?[locale] ?? _t[key]?['pt'] ?? key;

  /// Message d'erreur : code connu traduit, sinon le texte (déjà traduit) du serveur.
  String error(Object e) {
    final key = e.toString();
    return _t.containsKey(key) ? t(key) : key;
  }

  String status(String value) => t('st_$value');

  /// « 1 loja », « 2 lojas ».
  String count(int n, String singular, String plural) => '$n ${t(n == 1 ? singular : plural)}';
}
