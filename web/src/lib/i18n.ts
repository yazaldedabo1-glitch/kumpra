// Textes de la vitrine : portugais (référence), kriol (à faire relire par un locuteur natif), français.
export const locales = ['pt', 'kea', 'fr'] as const;
export type Locale = (typeof locales)[number];
export const defaultLocale: Locale = 'pt';
export const localeNames: Record<Locale, string> = { pt: 'Português', kea: 'Kriol', fr: 'Français' };
// Balise hreflang : le kriol de Guinée-Bissau a le code ISO 639-3 « pov ».
export const htmlLang: Record<Locale, string> = { pt: 'pt-GW', kea: 'pov', fr: 'fr' };

export function isLocale(value: string): value is Locale {
  return (locales as readonly string[]).includes(value);
}

const dictionary = {
  tagline: {
    pt: 'Compras online em Bissau. Paga na entrega.',
    kea: 'Kumpra na internet na Bisau. Paga ora ku i tchiga.',
    fr: 'Achats en ligne à Bissau. Payez à la livraison.',
  },
  hero_title: {
    pt: 'Tudo o que precisa, entregue à sua porta em Bissau',
    kea: 'Tudu ku bu mesti, intregadu na bu porta na Bisau',
    fr: 'Tout ce qu’il vous faut, livré chez vous à Bissau',
  },
  hero_text: {
    pt: 'Telemóveis, moda, beleza e casa de vendedores verificados. Paga só quando receber.',
    kea: 'Telefoni, ropa, beleza ku kusas di kasa di bendedoris verifikadu. Bu ta paga son ora ku bu risibi.',
    fr: 'Téléphones, mode, beauté et maison de vendeurs vérifiés. Vous payez seulement à la réception.',
  },
  verified_sellers: { pt: 'Vendedores verificados', kea: 'Bendedoris verifikadu', fr: 'Vendeurs vérifiés' },
  pay_on_delivery: { pt: 'Paga na entrega', kea: 'Paga na intrega', fr: 'Paiement à la livraison' },
  moto_delivery: { pt: 'Entrega de mota em Bissau', kea: 'Intrega di mota na Bisau', fr: 'Livraison à moto dans Bissau' },
  real_photos: { pt: 'Fotos reais', kea: 'Fotu di bardadi', fr: 'Vraies photos' },
  categories: { pt: 'Categorias', kea: 'Kategorias', fr: 'Catégories' },
  best_sellers: { pt: 'Mais vendidos em Bissau', kea: 'Ku mas bindi na Bisau', fr: 'Meilleures ventes à Bissau' },
  see_all: { pt: 'Ver tudo', kea: 'Odja tudu', fr: 'Tout voir' },
  from: { pt: 'desde', kea: 'di', fr: 'à partir de' },
  out_of_stock: { pt: 'Esgotado', kea: 'Kaba', fr: 'Épuisé' },
  in_stock: { pt: 'Em stock', kea: 'Tene', fr: 'En stock' },
  options: { pt: 'Opções', kea: 'Opsons', fr: 'Options' },
  sold_by: { pt: 'Vendido por', kea: 'Bindidu pa', fr: 'Vendu par' },
  see_shop: { pt: 'Ver todos os produtos da loja', kea: 'Odja tudu produtu di loja', fr: 'Voir tous les produits de la boutique' },
  shop_no_products: { pt: 'Esta loja ainda não tem produtos à venda.', kea: 'Es loja inda ka tene produtu pa bindi.', fr: "Cette boutique n'a pas encore de produits en vente." },
  shop_contact: { pt: 'Falar com a loja no WhatsApp', kea: 'Fala ku loja na WhatsApp', fr: 'Écrire à la boutique sur WhatsApp' },
  verified: { pt: 'Verificado', kea: 'Verifikadu', fr: 'Vérifié' },
  delivery_bissau: { pt: 'Entrega em Bissau', kea: 'Intrega na Bisau', fr: 'Livraison à Bissau' },
  delivery_note: {
    pt: 'Chega em {range}, conforme o bairro. Paga na entrega ou com Orange Money.',
    kea: 'I ta tchiga na {range}, konformi bairu. Paga na intrega o ku Orange Money.',
    fr: 'Arrive en {range} selon le quartier. Payez à la livraison ou avec Orange Money.',
  },
  order_whatsapp: { pt: 'Encomendar pelo WhatsApp', kea: 'Pidi pa WhatsApp', fr: 'Commander par WhatsApp' },
  order_message: {
    pt: 'Olá Kumpra! Quero encomendar:',
    kea: 'Olá Kumpra! N misti kumpra:',
    fr: 'Bonjour Kumpra ! Je voudrais commander :',
  },
  get_app: { pt: 'Comprar na app Kumpra', kea: 'Kumpra na app Kumpra', fr: 'Acheter dans l’app Kumpra' },
  app_soon: { pt: 'App Android em breve', kea: 'App Android na tchiga', fr: 'App Android bientôt' },
  share: { pt: 'Partilhar no WhatsApp', kea: 'Partilha na WhatsApp', fr: 'Partager sur WhatsApp' },
  products: { pt: 'produtos', kea: 'produtus', fr: 'produits' },
  no_products: { pt: 'Ainda não há produtos nesta categoria.', kea: 'Inda ka tene produtu na es kategoria.', fr: 'Pas encore de produits dans cette catégorie.' },
  home: { pt: 'Início', kea: 'Kumsada', fr: 'Accueil' },
  how_title: { pt: 'Como funciona', kea: 'Kuma ku i ta bai', fr: 'Comment ça marche' },
  how_1: { pt: 'Escolha o produto e encomende pela app ou WhatsApp.', kea: 'Kudji produtu i pidi pa app o WhatsApp.', fr: 'Choisissez le produit et commandez par l’app ou WhatsApp.' },
  how_2: { pt: 'Indique o bairro e um ponto de referência.', kea: 'Fala bairu ku un ponto di referénsia.', fr: 'Indiquez le quartier et un point de repère.' },
  how_3: { pt: 'O estafeta entrega e paga na hora.', kea: 'Estafeta ta intrega i bu ta paga na ora.', fr: 'Le livreur livre et vous payez sur place.' },
  sell_title: { pt: 'Tem uma loja em Bissau?', kea: 'Bu tene loja na Bisau?', fr: 'Vous avez une boutique à Bissau ?' },
  sell_text: { pt: 'Venda na Kumpra: nós tratamos da entrega e do pagamento.', kea: 'Bindi na Kumpra: anos no ta trata di intrega ku pagamentu.', fr: 'Vendez sur Kumpra : nous gérons la livraison et le paiement.' },
  seller_login: { pt: 'Já vende na Kumpra? Entrar', kea: 'Bu ta bindi dja na Kumpra? Entra', fr: 'Déjà vendeur sur Kumpra ? Se connecter' },
  sell_cta: { pt: 'Quero vender', kea: 'N misti bindi', fr: 'Je veux vendre' },
  sell_message: { pt: 'Olá Kumpra! Quero vender na Kumpra.', kea: 'Olá Kumpra! N misti bindi na Kumpra.', fr: 'Bonjour Kumpra ! Je voudrais vendre sur Kumpra.' },
  demo_note: {
    pt: 'Pré-visualização: produtos de demonstração.',
    kea: 'Pre-vizualizason: produtus di demonstrason.',
    fr: 'Préversion : produits de démonstration.',
  },
  language: { pt: 'Língua', kea: 'Lingu', fr: 'Langue' },
  not_found: { pt: 'Página não encontrada.', kea: 'Ka nuntra pajina.', fr: 'Page introuvable.' },
  reviews: { pt: 'avaliações', kea: 'avaliasons', fr: 'avis' },
  similar_products: { pt: 'Produtos semelhantes', kea: 'Produtus parsidu', fr: 'Produits similaires' },
  more_from_shop: { pt: 'Mais de {shop}', kea: 'Mas di {shop}', fr: 'Plus chez {shop}' },
  reviews_title: { pt: 'Avaliações dos clientes', kea: 'Avaliason di klientis', fr: 'Avis des clients' },
  no_reviews: { pt: 'Ainda sem avaliações', kea: 'Inda ka tene avaliason', fr: 'Pas encore d’avis' },
  verified_buyer: { pt: 'Compra verificada', kea: 'Kumpra konfirmadu', fr: 'Achat vérifié' },
  sales: { pt: 'vendas', kea: 'bendas', fr: 'ventes' },
  for_you: { pt: 'Escolhidos para si', kea: 'Kuledu pa bo', fr: 'Choisis pour vous' },
  for_you_sub: {
    pt: 'Segundo o que viu e procurou na Kumpra',
    kea: 'Konformi kusa ku bu odja ku bu buska na Kumpra',
    fr: 'Selon ce que vous avez regardé et cherché sur Kumpra',
  },
  popular: { pt: 'Populares agora', kea: 'Ku mas na moda gosi', fr: 'Populaires en ce moment' },
  cookies_text: {
    pt: 'Usamos um cookie para lembrar os produtos que vê e sugerir outros do seu gosto. Nada é vendido a terceiros e pode mudar de ideia a qualquer momento.',
    kea: 'No ta usa un cookie pa lembra produtu ku bu odja i mostra utrus ku bu na gosta. Nada ka ta bindidu pa utrus i bu pudi muda di ideia na kualker ora.',
    fr: 'Nous utilisons un cookie pour retenir les produits que vous regardez et vous en suggérer d’autres à votre goût. Rien n’est vendu à des tiers et vous pouvez changer d’avis à tout moment.',
  },
  cookies_accept: { pt: 'Aceitar', kea: 'Aseta', fr: 'Accepter' },
  cookies_refuse: { pt: 'Recusar', kea: 'Ka aseta', fr: 'Refuser' },
  cookies_settings: { pt: 'Cookies e sugestões', kea: 'Cookies ku sujeston', fr: 'Cookies et suggestions' },
} satisfies Record<string, Record<Locale, string>>;

export type MessageKey = keyof typeof dictionary;

export function t(locale: Locale, key: MessageKey): string {
  return dictionary[key][locale] ?? dictionary[key].pt;
}
