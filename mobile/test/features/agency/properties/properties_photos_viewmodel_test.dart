import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/features/agency/properties/services/unit_photos_service.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/unit_photos_viewmodel.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/write_guard.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'properties_api.dart';

(FakeApiClient, PropertiesApi) _server() {
  final server = PropertiesApi();
  return (FakeApiClient(server.call), server);
}

Object _refusal(String name, int status) =>
    apiProblem('agency/properties/$name', status: status);

List<RecordedCall> _writes(FakeApiClient api) =>
    api.calls.where((c) => c.method != 'GET').toList();

String get _org => agencyOrgId;

void main() {
  group('photos', () {
    UnitPhotosViewModel open(FakeApiClient api) =>
        UnitPhotosViewModel(UnitPhotosService(api), _org, unitA1);

    test('ajout : une requête multipart, champ photo', () async {
      final (api, _) = _server();
      final viewModel = open(api);
      await viewModel.load();
      final attempt = await viewModel.add(pngHeader(), 'salon.png');
      expect(attempt.status, UploadStatus.sending);
      expect(viewModel.failedUploads, isEmpty);
      final post = _writes(api).single;
      expect(post.path, '/org/$_org/units/$unitA1/photos');
      final form = post.body! as FormData;
      expect(form.files.single.key, 'photo');
      expect(form.files.single.value.contentType?.mimeType, 'image/png');
    });

    test('type refusé : aucune requête, échec listé par fichier', () async {
      final (api, _) = _server();
      final viewModel = open(api);
      await viewModel.load();
      final attempt = await viewModel.add(
        Uint8List.fromList([1, 2, 3, 4]),
        'note.txt',
      );
      expect(attempt.status, UploadStatus.failed);
      expect(attempt.error, contains('JPEG, PNG et WebP'));
      expect(_writes(api), isEmpty);
      expect(viewModel.failedUploads.single.name, 'note.txt');
      viewModel.dismiss(attempt);
      expect(viewModel.failedUploads, isEmpty);
    });

    test('429 : message du serveur, échec listé, reprise possible', () async {
      final (api, server) = _server();
      server.script['POST /units/$unitA1/photos'] = [
        _refusal('problem_too_many_requests', 429),
      ];
      final viewModel = open(api);
      await viewModel.load();
      final attempt = await viewModel.add(pngHeader(), 'salon.png');
      expect(attempt.status, UploadStatus.failed);
      expect(attempt.error, contains('Trop de requêtes'));
      final retried = await viewModel.retry(attempt);
      expect(retried.status, UploadStatus.sending);
      expect(viewModel.failedUploads, isEmpty);
    });

    test('limite de douze photos : message du serveur expliqué', () async {
      final (api, server) = _server();
      server.script['POST /units/$unitA1/photos'] = [
        _refusal('problem_unit_photos_limit', 409),
      ];
      final viewModel = open(api);
      await viewModel.load();
      final attempt = await viewModel.add(pngHeader(), 'salon.png');
      expect(attempt.error, contains('12 photos'));
    });

    test('réordonner : toutes les photos, la deuxième d’abord', () async {
      final (api, _) = _server();
      final viewModel = open(api);
      await viewModel.load();
      final photos = viewModel.state.dataOrNull!;
      await viewModel.move(photos.first, by: 1);
      final post = _writes(api).single;
      expect(post.path, endsWith('/photos/reorder'));
      expect((post.body! as Map)['photo_ids'], [photo2, photo1]);
    });

    test('déplacer hors limites : rien n’est envoyé', () async {
      final (api, _) = _server();
      final viewModel = open(api);
      await viewModel.load();
      final outcome = await viewModel.move(
        viewModel.state.dataOrNull!.first,
        by: -1,
      );
      expect(outcome, isA<WriteSkipped>());
      expect(_writes(api), isEmpty);
    });

    test('couverture, légende, suppression : bonnes requêtes', () async {
      final (api, _) = _server();
      final viewModel = open(api);
      await viewModel.load();
      final second = viewModel.state.dataOrNull!.last;
      await viewModel.makeCover(second);
      await viewModel.setCaption(second, ' Cuisine ');
      await viewModel.remove(second);
      final writes = _writes(api);
      expect(writes.map((c) => c.method), ['PATCH', 'PATCH', 'DELETE']);
      expect(writes[0].body, {'is_cover': true});
      expect(writes[1].body, {'caption': 'Cuisine'});
      expect(writes[2].path, endsWith('/photos/$photo2'));
    });
  });
}
