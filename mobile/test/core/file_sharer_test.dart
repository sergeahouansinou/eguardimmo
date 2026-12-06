import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  late Directory temp;

  setUp(() async => temp = await Directory.systemTemp.createTemp('sharer'));
  tearDown(() => temp.delete(recursive: true));

  Directory shares() => Directory('${temp.path}/${FileSharer.folderName}');

  test('le PDF est présenté puis effacé du disque', () async {
    final seen = <String, List<int>>{};
    final sharer = FileSharer(
      temporaryDirectory: () async => temp,
      present: (params) async {
        final file = File(params.files!.single.path);
        seen[file.uri.pathSegments.last] = await file.readAsBytes();
      },
    );

    await sharer.share(
      Uint8List.fromList([37, 80, 68, 70]),
      fileName: 'Quittance-Q-2026/12.pdf',
      mimeType: 'application/pdf',
    );

    expect(seen, {
      'Quittance-Q-2026_12.pdf': [37, 80, 68, 70],
    });
    expect(shares().listSync(recursive: true), isEmpty);
  });

  test('copie effacée même si la feuille de partage échoue', () async {
    final sharer = FileSharer(
      temporaryDirectory: () async => temp,
      present: (_) async => throw const FileSystemException('feuille'),
    );

    await expectLater(
      sharer.share(
        Uint8List(1),
        fileName: 'Avis.pdf',
        mimeType: 'application/pdf',
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(shares().listSync(recursive: true), isEmpty);
  });

  test('une copie laissée par un partage interrompu est purgée', () async {
    final stale = File('${shares().path}/ancien/Avis-1.pdf')
      ..createSync(recursive: true);
    final sharer = FileSharer(
      temporaryDirectory: () async => temp,
      present: (ShareParams _) async {},
    );

    await sharer.share(
      Uint8List(1),
      fileName: 'Avis-2.pdf',
      mimeType: 'application/pdf',
    );

    expect(stale.existsSync(), isFalse);
  });

  test('nom de fichier réduit à un jeu de caractères sûr', () {
    expect(FileSharer.safeName('../../etc/passwd'), '_.._etc_passwd');
    expect(FileSharer.safeName('Avis 12 é.pdf'), 'Avis_12__.pdf');
    expect(FileSharer.safeName('...'), 'document');
  });
}
