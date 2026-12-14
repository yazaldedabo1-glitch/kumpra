import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/screens/account_pages.dart';
import 'package:kumpra_client/screens/login_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, AppState state, Widget home) async {
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: home)));
  await tester.pumpAndSettle();
}

/// Connexion par téléphone ou e-mail + mot de passe, création de compte, changement de mot de passe.
void main() {
  test('API : connexion, création de compte et mot de passe', () async {
    final calls = <String, Map<String, dynamic>>{};
    final client = MockClient((request) async {
      final body = request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;
      calls['${request.method} ${request.url.path}'] = body;
      if (request.url.path == '/api/v1/me/password') return http.Response('', 204);
      return http.Response(
        jsonEncode({
          'token': 'tok',
          'user': {'phone': '+245955123456', 'name': 'Aissatu', 'email': 'a@b.gw', 'has_password': true},
        }),
        request.url.path.endsWith('register') ? 201 : 200,
        headers: {'content-type': 'application/json'},
      );
    });
    final repo = ApiRepository('http://test', client: client);

    final user = await repo.login('a@b.gw', 'segredo123');
    expect(user.hasPassword, isTrue);
    expect(repo.sessionToken, 'tok');
    expect(calls['POST /api/v1/auth/login'], {'login': 'a@b.gw', 'password': 'segredo123', 'device_name': 'app-cliente'});

    await repo.register(name: ' Aissatu ', phone: '+245955123456', email: '', password: 'segredo123');
    expect(calls['POST /api/v1/auth/register'], {
      'name': 'Aissatu',
      'phone': '+245955123456',
      'password': 'segredo123',
      'password_confirmation': 'segredo123',
      'device_name': 'app-cliente',
    });

    await repo.setPassword(password: 'novasenha1');
    expect(calls['PUT /api/v1/me/password'], {'password': 'novasenha1', 'password_confirmation': 'novasenha1'});
  });

  testWidgets('connexion par mot de passe (démo), téléphone prérempli', (tester) async {
    final state = AppState(DemoRepository());
    await _pump(tester, state, const LoginScreen(initialPhone: '+245955123456'));

    expect(find.text('955 12 34 56'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('login_password')), 'errada123');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_error')), findsOneWidget);
    expect(state.signedIn, isFalse);

    await tester.enterText(find.byKey(const Key('login_password')), DemoRepository.demoPassword);
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(state.signedIn, isTrue);
    expect(state.user!.phone, '+245955123456');
  });

  testWidgets('création de compte : nom, numéro, mots de passe identiques', (tester) async {
    final state = AppState(DemoRepository());
    await _pump(tester, state, const LoginScreen());

    await tester.tap(find.byKey(const Key('login_create')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register_name')), 'Aissatu Djaló');
    await tester.enterText(find.byKey(const Key('login_phone')), '955 12 34 56');
    await tester.enterText(find.byKey(const Key('register_password')), 'segredo123');
    await tester.enterText(find.byKey(const Key('register_confirm')), 'segredo124');
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();
    expect(find.text('As palavras-passe não são iguais.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('register_confirm')), 'segredo123');
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();
    expect(state.user?.name, 'Aissatu Djaló');
    expect(await tester.runAsync(() => state.repository.login('+245955123456', 'segredo123')), isNotNull);
  });

  testWidgets('compte créé par code : choisir un mot de passe', (tester) async {
    final state = AppState(DemoRepository());
    await tester.runAsync(() => state.signIn('+245955123456', DemoRepository.demoCode));
    expect(state.user!.hasPassword, isFalse);
    await _pump(tester, state, const PasswordScreen());

    expect(find.byKey(const Key('password_current')), findsNothing);
    await tester.enterText(find.byKey(const Key('password_new')), 'curta');
    await tester.enterText(find.byKey(const Key('password_confirm')), 'curta');
    await tester.tap(find.byKey(const Key('password_save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('password_error')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('password_new')), 'novasenha1');
    await tester.enterText(find.byKey(const Key('password_confirm')), 'novasenha1');
    await tester.tap(find.byKey(const Key('password_save')));
    await tester.pumpAndSettle();
    expect(state.user!.hasPassword, isTrue);
    expect(await tester.runAsync(() => state.repository.login('955123456', 'novasenha1')), isNotNull);
  });
}
