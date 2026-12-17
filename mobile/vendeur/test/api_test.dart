import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kumpra_vendeur/data/api_repository.dart';
import 'package:kumpra_vendeur/models.dart';

void main() {
  test('accepte le contrat avec la case cochée, la langue et le nom', () async {
    late Map<String, dynamic> sent;
    final repo = ApiRepository(
      'https://api.test',
      client: MockClient((req) async {
        expect(req.url.path, '/api/v1/seller/contract');
        expect(req.headers['Authorization'], 'Bearer tok');
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'data': {'version': '2026-12', 'current': true, 'locale': 'fr', 'signer_name': 'Aua', 'accepted_at': '2026-12-17T10:00:00Z'},
          }),
          201,
        );
      }),
    );
    repo.resume(const Seller(name: 'Aua', phone: '+245955000301', token: 'tok'));

    final a = await repo.acceptContract(version: '2026-12', locale: 'fr', signerName: 'Aua');
    expect(sent, {'version': '2026-12', 'locale': 'fr', 'signer_name': 'Aua', 'accepted': true, 'channel': 'app-vendeur'});
    expect(a.current, isTrue);
  });

  test('envoie une pièce d identité seule en multipart', () async {
    final repo = ApiRepository(
      'https://api.test',
      client: MockClient((req) async {
        expect(req.url.path, '/api/v1/seller/shop/identity');
        expect(req.headers['content-type'], startsWith('multipart/form-data'));
        final body = utf8.decode(req.bodyBytes, allowMalformed: true);
        expect(body, contains('name="document_type"'));
        expect(body, contains('name="selfie"; filename="selfie.mp4"'));
        expect(body, isNot(contains('name="front"')));
        return http.Response(
          jsonEncode({
            'data': {
              'document_type': 'passport',
              'has_selfie': true,
              'complete': false,
              'missing': ['front'],
            },
          }),
          200,
        );
      }),
    );
    final id = await repo.sendIdentity(documentType: 'passport', selfie: const PickedFile('selfie.mp4', [1, 2, 3], 'video/mp4'));
    expect(id.hasSelfie, isTrue);
    expect(id.missing, ['front']);
  });

  test('inscription : nom, téléphone, e-mail, mot de passe confirmé', () async {
    late Map<String, dynamic> sent;
    final repo = ApiRepository('https://api.test', client: MockClient((req) async {
      expect(req.url.path, '/api/v1/auth/register');
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(jsonEncode({'token': 't1', 'user': {'name': 'Aua', 'phone': '+245955443322', 'role': 'customer'}}), 201);
    }));
    final seller = await repo.register(name: ' Aua ', phone: '+245955443322', email: 'aua@x.gw', password: 'segredo123');
    expect(sent['password_confirmation'], 'segredo123');
    expect(sent['name'], 'Aua');
    expect(sent['device_name'], 'app-vendeur');
    expect(seller.token, 't1');
  });

  test('sans boutique : null, pas une erreur', () async {
    final repo = ApiRepository('https://api.test', client: MockClient((req) async => http.Response('{"message":"Loja não encontrada."}', 404)));
    expect(await repo.shop(), isNull);
  });

  test('fichier trop lourd pour le serveur', () async {
    final repo = ApiRepository('https://api.test', client: MockClient((req) async => http.Response('<html>413</html>', 413)));
    expect(
      () => repo.sendIdentity(front: const PickedFile('a.jpg', [1], 'image/jpeg')),
      throwsA(isA<ApiFailure>().having((e) => e.message, 'message', 'file_too_big')),
    );
  });
}
