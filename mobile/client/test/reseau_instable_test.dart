import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/data/offline_repository.dart';
import 'package:kumpra_client/models.dart';

http.Response _json(Object data, [int status = 200]) => http.Response(jsonEncode(data), status, headers: {'content-type': 'application/json'});

const _categories = {
  'data': [
    {'id': 1, 'slug': 'telemoveis', 'name': 'Telemóveis', 'icon': 'phone', 'children': []},
  ],
};

void main() {
  ApiRepository repo(MockClient client) => ApiRepository('https://api.kumpra.gw', client: client)..retryDelays = const [Duration.zero, Duration.zero];

  test('lecture réessayée après une coupure puis une page HTML du proxy', () async {
    var calls = 0;
    final api = repo(MockClient((req) async {
      calls++;
      if (calls == 1) throw http.ClientException('Connection reset');
      if (calls == 2) return http.Response('<html>502 Bad Gateway</html>', 502);
      return _json(_categories);
    }));

    final categories = await api.categories();
    expect(categories.single.slug, 'telemoveis');
    expect(calls, 3);
  });

  test('après 3 essais : échec réseau propre (pas d\'exception de lecture JSON)', () async {
    var calls = 0;
    final api = repo(MockClient((req) async {
      calls++;
      return http.Response('<html>Portail wifi</html>', 200);
    }));

    await expectLater(api.categories(), throwsA(isA<ApiFailure>().having((e) => e.message, 'message', 'network')));
    expect(calls, 3);
  });

  test('une erreur normale de l\'API (404, 422) n\'est pas réessayée', () async {
    var calls = 0;
    final api = repo(MockClient((req) async {
      calls++;
      return _json({'message': 'Produto não encontrado.'}, 404);
    }));

    await expectLater(api.product('x'), throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 404)));
    expect(calls, 1);
  });

  test('une écriture n\'est jamais renvoyée automatiquement', () async {
    var calls = 0;
    final api = repo(MockClient((req) async {
      calls++;
      throw http.ClientException('reset');
    }));

    await expectLater(api.setFavorite(1, true), throwsA(isA<ApiFailure>()));
    expect(calls, 1);
  });

  test('serveur en panne (500 avec JSON) : la copie du téléphone sert', () async {
    var down = false;
    final store = MemoryStore();
    final offline = OfflineRepository(repo(MockClient((req) async => down ? _json({'message': 'Server Error'}, 500) : _json(_categories))), store);

    expect((await offline.categories()).single.slug, 'telemoveis');
    down = true;
    expect((await offline.categories()).single.slug, 'telemoveis');
    expect(offline.offline.value, isTrue);
  });
}
