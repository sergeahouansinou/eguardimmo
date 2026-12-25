import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/core/services/local_traces.dart';
import 'package:eguardimmo/features/auth/viewmodels/session_viewmodel.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('purge à chaque passage à l’état déconnecté, une seule fois', () async {
    var copies = 0;
    var tiles = 0;
    final traces = LocalTraces(
      purgeCopies: () async => copies += 1,
      clearMapTiles: () async => tiles += 1,
    );

    await traces.bind(const SessionChecking());
    expect((copies, tiles), (0, 0));
    await traces.bind(const SignedOut());
    await traces.bind(const SignedOut(notice: 'expirée'));
    expect((copies, tiles), (1, 1));
    await traces.bind(const SessionUnverifiable('panne'));
    await traces.bind(const SignedOut());
    expect((copies, tiles), (2, 2));
  });

  test('le cache disque des tuiles est réellement supprimé', () async {
    final root = Directory.systemTemp.createTempSync('tuiles');
    addTearDown(() => root.deleteSync(recursive: true));
    final cache = BuiltInMapCachingProvider.getOrCreateInstance(
      cacheDirectory: root.path,
    );
    await cache.putTile(
      url: 'https://tuiles.test/1/1/1.png',
      metadata: CachedMapTileMetadata(
        staleAt: DateTime.utc(2030),
        lastModified: null,
        etag: null,
      ),
      bytes: Uint8List.fromList([1]),
    );
    final folder = Directory('${root.path}/fm_cache');
    // Détruire pendant le démarrage de l'isolat d'écriture le ferait planter.
    while (folder.listSync().length < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    await LocalTraces(purgeCopies: () async {}).bind(const SignedOut());

    expect(folder.existsSync(), isFalse);
  });
}
