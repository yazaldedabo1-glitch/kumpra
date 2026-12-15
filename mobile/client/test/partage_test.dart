import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/share.dart';

void main() {
  test('adresse de la vitrine : SITE_URL, sinon API sans « api. », sinon pas de lien', () {
    expect(siteBaseUrl(site: 'https://kumpra.gw/', api: ''), 'https://kumpra.gw');
    expect(siteBaseUrl(site: '', api: 'http://api.kumpra.ipdozepedras.com'), 'http://kumpra.ipdozepedras.com');
    expect(siteBaseUrl(site: '', api: 'http://192.168.1.10:8000'), isNull);
    expect(siteBaseUrl(site: '', api: ''), isNull);
  });

  test('message WhatsApp : nom, prix, boutique et lien de la page produit', () async {
    final p = (await DemoRepository().products()).firstWhere((p) => p.slug == 'tecno-spark-20');
    final text = productShareText(p, 'kea', site: 'https://kumpra.gw');
    expect(text.split('\n'), ['Tecno Spark 20', contains('FCFA'), 'https://kumpra.gw/kea/p/tecno-spark-20']);
    expect(text.split('\n')[1], contains(p.shop.name));

    final uri = whatsappShareUri(text);
    expect(uri.host, 'wa.me');
    expect(uri.queryParameters['text'], text);

    // démo, sans vitrine : texte seul
    expect(productShareText(p, 'pt').split('\n'), hasLength(2));
  });
}
