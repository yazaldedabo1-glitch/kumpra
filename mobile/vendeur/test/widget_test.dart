import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_vendeur/data/demo_repository.dart';
import 'package:kumpra_vendeur/main.dart';
import 'package:kumpra_vendeur/media.dart';
import 'package:kumpra_vendeur/models.dart';
import 'package:kumpra_vendeur/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

AppState demoState({bool verified = false}) => AppState(
  DemoRepository(latency: Duration.zero, verified: verified),
  demo: true,
  media: FakeMediaPicker(),
);

/// Écran de téléphone haut : formulaires entiers sans défiler.
void tallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> signIn(WidgetTester tester, AppState state) async {
  tallPhone(tester);
  await tester.pumpWidget(SellerApp(state: state));
  await tester.tap(find.byKey(const Key('toggle_login_mode')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('phone')), DemoRepository.demoPhone);
  await tester.tap(find.text('Receber código'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('code')), DemoRepository.demoCode);
  await tester.tap(find.text('Entrar'));
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  test('lit le JSON de ShopResource avec dossier et contrat', () {
    final shop = Shop.fromJson({
      'id': 3,
      'name': 'Loja',
      'neighborhood': 'Bandim',
      'status': 'pending',
      'identity': {'document_type': 'passport', 'has_front': true, 'has_back': false, 'has_selfie': true, 'complete': true, 'missing': []},
      'contract': {'version': '2026-12', 'current': true, 'locale': 'kea', 'signer_name': 'Aua', 'accepted_at': '2026-12-17T10:00:00Z'},
    });
    expect(shop.identity.complete, isTrue);
    expect(shop.identity.isPassport, isTrue);
    expect(shop.contractOk, isTrue);
    expect(shop.contract!.locale, 'kea');
    expect(Shop.fromJson({'id': 1, 'name': 'X', 'neighborhood': 'Y', 'status': 'rejected', 'contract': null}).contractOk, isFalse);
  });

  testWidgets('un nouveau vendeur ouvre sa boutique : boutique, identité, contrat', (tester) async {
    final state = demoState();
    await signIn(tester, state);

    // étape 1 : la boutique
    expect(find.text('Abrir a sua loja na Kumpra'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('shop_name')), 'Loja Aua');
    await tester.enterText(find.byKey(const Key('shop_neighborhood')), 'Bandim');
    await tapKey(tester, 'shop_save');
    expect(find.text('Abertura da loja'), findsOneWidget);
    expect(find.text('Em verificação'), findsOneWidget);

    // étape 2 : bilhete recto, verso, selfie vidéo
    await tapKey(tester, 'step_identity');
    for (final slot in ['slot_front', 'slot_back', 'slot_selfie']) {
      await tester.tap(find.descendant(of: find.byKey(Key(slot)), matching: find.byType(FilledButton)));
      await tester.pumpAndSettle();
    }
    expect(find.text('Dossier de identidade completo.'), findsOneWidget);
    expect(state.shop!.identity.complete, isTrue);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // étape 3 : le contrat, lu en kriol, case cochée, nom, validation
    await tapKey(tester, 'step_contract');
    await tester.tap(find.byKey(const Key('lang_kea')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kontratu di bindidur'), findsOneWidget);
    final accept = find.byKey(const Key('contract_accept'));
    await tester.ensureVisible(accept);
    expect(tester.widget<FilledButton>(accept).onPressed, isNull); // pas cochée
    await tester.enterText(find.byKey(const Key('signer_name')), 'Aua Djaló');
    await tapKey(tester, 'contract_check');
    await tapKey(tester, 'contract_accept');
    expect(find.byKey(const Key('contract_accepted')), findsOneWidget);
    expect(state.shop!.contract!.locale, 'kea');
    expect(state.shop!.contract!.signerName, 'Aua Djaló');

    // copie PDF : en démo, pas de serveur
    await tapKey(tester, 'contract_download');
    expect(find.text('Demonstração: sem servidor, não há cópia PDF.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.textContaining('Tudo enviado'), findsOneWidget);

    // la démo « valide » : l'espace vendeur s'ouvre
    await tapKey(tester, 'demo_verify');
    expect(find.text('Encomendas'), findsWidgets);
    expect(find.text('KMP-24017'), findsOneWidget);
  });

  testWidgets('inscription : compte, boutique et conditions dans un seul formulaire', (tester) async {
    final state = demoState();
    tallPhone(tester);
    await tester.pumpWidget(SellerApp(state: state));
    expect(find.byKey(const Key('login_id')), findsOneWidget); // téléphone ou e-mail + mot de passe par défaut
    await tapKey(tester, 'open_register');

    await tester.enterText(find.byKey(const Key('reg_name')), 'Aua Djaló');
    await tester.enterText(find.byKey(const Key('reg_phone')), '955 44 33 22');
    await tester.enterText(find.byKey(const Key('reg_email')), 'aua@exemplo.gw');
    await tester.enterText(find.byKey(const Key('reg_password')), 'segredo123');
    await tester.enterText(find.byKey(const Key('reg_password2')), 'segredo12');
    await tester.enterText(find.byKey(const Key('reg_shop')), 'Loja Aua');
    await tester.enterText(find.byKey(const Key('reg_neighborhood')), 'Bandim');
    await tapKey(tester, 'reg_submit');
    expect(find.text('As palavras-passe não são iguais.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reg_password2')), 'segredo123');
    await tapKey(tester, 'reg_submit');
    expect(find.byKey(const Key('reg_error')), findsOneWidget); // conditions pas cochées
    expect(state.signedIn, isFalse);

    // lecture des conditions en kriol, puis case cochée
    await tapKey(tester, 'read_terms');
    await tester.tap(find.byKey(const Key('lang_kea')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kontratu di bindidur'), findsOneWidget);
    await tapKey(tester, 'terms_close');
    await tapKey(tester, 'reg_terms');
    await tapKey(tester, 'reg_submit');

    expect(state.signedIn, isTrue);
    expect(state.shop!.name, 'Loja Aua');
    expect(state.shop!.contract!.locale, 'kea');
    expect(state.shop!.contract!.signerName, 'Aua Djaló');
    // l'app ouvre directement le scan de la pièce d'identité
    expect(find.byKey(const Key('slot_front')), findsOneWidget);
    expect(find.byKey(const Key('slot_selfie')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // il ne reste que l'identité
    expect(find.text('Abertura da loja'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('step_contract')), matching: find.text('Feito')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('step_identity')), matching: find.text('Por fazer')), findsOneWidget);
  });

  testWidgets('le vendeur confirme puis prépare une commande', (tester) async {
    final state = demoState(verified: true);
    await signIn(tester, state);

    expect(find.text('Por confirmar'), findsWidgets);
    await tapKey(tester, 'act_KMP-24017');
    expect(state.orders.firstWhere((o) => o.reference == 'KMP-24017').toPrepare, isTrue);
    await tapKey(tester, 'act_KMP-24017');
    expect(state.orders.firstWhere((o) => o.reference == 'KMP-24017').toHandle, isFalse);
  });

  testWidgets('le vendeur ajoute un produit avec une photo', (tester) async {
    final state = demoState(verified: true);
    await signIn(tester, state);

    await tester.tap(find.text('Produtos'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'new_product');
    await tester.enterText(find.byKey(const Key('product_name')), 'Vestido de pano');
    await tester.enterText(find.byKey(const Key('product_price')), '15000');
    await tester.enterText(find.byKey(const Key('product_stock')), '4');
    await tester.tap(find.byKey(const Key('product_category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Moda').last);
    await tester.pumpAndSettle();
    await tapKey(tester, 'product_save');
    expect(state.products.first.name, 'Vestido de pano');

    await tapKey(tester, 'add_photo');
    expect(state.products.first.images, hasLength(1));
  });

  testWidgets('une nouvelle version du contrat affiche un bandeau', (tester) async {
    final state = demoState(verified: true);
    await signIn(tester, state);
    expect(find.byKey(const Key('contract_banner')), findsNothing);

    state.shop = state.shop!.copyWith(
      contract: Agreement(version: '2026-01', current: false, locale: 'pt', signerName: 'Aua', acceptedAt: DateTime(2026)),
    );
    state.dismissNewOrders(); // notifie
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('contract_banner')), findsOneWidget);
  });
}
