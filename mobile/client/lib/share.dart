import 'models.dart';
import 'theme.dart';

/// Adresse de la vitrine web (pages produits avec aperçu WhatsApp), ex. --dart-define=SITE_URL=https://kumpra.gw.
const _siteUrlDefine = String.fromEnvironment('SITE_URL');
const _apiUrlDefine = String.fromEnvironment('API_URL');

/// Vitrine web : SITE_URL, sinon l'adresse de l'API sans « api. » (https://api.kumpra.gw → https://kumpra.gw).
/// Null en démo : on partage le texte sans lien.
String? siteBaseUrl({String site = _siteUrlDefine, String api = _apiUrlDefine}) {
  if (site.isNotEmpty) return site.replaceAll(RegExp(r'/+$'), '');
  final uri = Uri.tryParse(api);
  if (uri == null || !uri.hasScheme || !uri.host.startsWith('api.')) return null;
  return uri.replace(host: uri.host.substring(4), path: '', query: null, fragment: null).toString().replaceAll(RegExp(r'[/?#]+$'), '');
}

/// Lien de la page produit sur la vitrine, dans la langue de l'app.
String? productPageUrl(Product p, String locale, {String? site}) {
  final base = site ?? siteBaseUrl();
  if (base == null) return null;
  return '$base/$locale/p/${Uri.encodeComponent(p.slug)}';
}

/// Message partagé : nom, prix, boutique et lien (l'aperçu avec la photo vient de la page web).
String productShareText(Product p, String locale, {String? site}) {
  final url = productPageUrl(p, locale, site: site);
  return [
    p.name,
    '${fcfa(p.priceFrom)} · ${p.shop.name}',
    ?url,
  ].join('\n');
}

/// Ouvre WhatsApp avec le message prêt ; la personne choisit le contact ou le groupe.
Uri whatsappShareUri(String text) => Uri.https('wa.me', '/', {'text': text});

/// Message pour partager une boutique : nom, quartier et lien de sa page sur la vitrine (/s/{slug}).
String shopShareText(Shop shop, String locale, {String? site}) {
  final base = site ?? siteBaseUrl();
  return [
    shop.name,
    if (shop.neighborhood.isNotEmpty) shop.neighborhood,
    if (base != null && shop.slug.isNotEmpty) '$base/$locale/s/${Uri.encodeComponent(shop.slug)}',
  ].join('\n');
}
