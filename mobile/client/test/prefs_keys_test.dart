import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/local_store.dart';

void main() {
  test('toutes les clés lues ou écrites sont dans la liste autorisée de PrefsStore', () {
    final pattern = RegExp(r"""store\.(?:read|write)\(\s*'([a-z_]+)'""");
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      used.addAll(pattern.allMatches(f.readAsStringSync()).map((m) => m.group(1)!));
    }
    expect(used, isNotEmpty);
    expect(used.difference(PrefsStore.keys), isEmpty, reason: 'clés manquantes dans PrefsStore.keys');
  });
}
