import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/tenant/models/tenant_intervention.dart';
import 'package:eguardimmo/features/tenant/services/tenant_maintenance_service.dart';
import 'package:eguardimmo/features/tenant/viewmodels/requests_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _tenantPhoto = '01a1ef81-5001-71af-be78-b8828b6906eb';
const _teamPhoto = '01a1ef81-5016-73f1-ad9a-cf712bed7b3a';
const _filesPath = '/tenant/interventions/$requestId/files';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

Object? _api(RecordedCall call) {
  if (call.method == 'DOWNLOAD' && call.path.startsWith('$_filesPath/')) {
    return _png;
  }
  if (call.method == 'POST' && call.path == _filesPath) {
    return apiFixture('tenant/intervention_open');
  }
  return tenantApi(call);
}

Future<Harness> _openPhotos(
  WidgetTester tester, {
  FakeHandler handler = _api,
  PhotoPicker? picker,
  Size size = const Size(375, 1400),
}) async {
  final app = await pumpApp(
    tester,
    handler: handler,
    location: '/profil/locataire/demandes/$requestId',
    size: size,
    photoPicker: picker,
  );
  return app;
}

void main() {
  test('fichiers : types, auteur et photos du locataire', () {
    final request = TenantIntervention.fromJson(
      apiObject('tenant/intervention_open')['data']! as Map<String, Object?>,
    );
    expect(request.files, hasLength(2));
    expect(request.photos.map((p) => p.kind), [
      RequestFileKind.photoBefore,
      RequestFileKind.photoBefore,
    ]);
    expect(request.tenantPhotoCount, 1);
    expect(
      () => RequestFile.fromJson({
        'id': _tenantPhoto,
        'kind': 'selfie',
        'uploaded_by': 'tenant',
      }),
      throwsFormatException,
    );
  });

  group('ViewModel', () {
    RequestDetailViewModel build(FakeApiClient api) =>
        RequestDetailViewModel(TenantMaintenanceService(api), requestId);

    test('photo téléchargée une fois ; un échec sort du cache', () async {
      var fail = true;
      final api = FakeApiClient((call) {
        if (call.method != 'DOWNLOAD') return null;
        if (fail) return networkFailure();
        return _png;
      });
      final viewModel = build(api);
      await expectLater(viewModel.file(_tenantPhoto), throwsA(anything));
      fail = false;
      expect(await viewModel.file(_tenantPhoto), _png);
      expect(await viewModel.file(_tenantPhoto), _png);
      expect(api.calls.where((c) => c.method == 'DOWNLOAD'), hasLength(2));
    });

    test(
      'octets illisibles : refusés puis retéléchargés au nouvel essai',
      () async {
        var bytes = Uint8List.fromList(utf8.encode('<html>erreur</html>'));
        final api = FakeApiClient(
          (call) => call.method == 'DOWNLOAD' ? bytes : null,
        );
        final viewModel = build(api);
        await expectLater(
          viewModel.file(_tenantPhoto),
          throwsA(isA<FileRejectedException>()),
        );
        bytes = _png;
        expect(await viewModel.file(_tenantPhoto), _png);
        expect(api.calls.where((c) => c.method == 'DOWNLOAD'), hasLength(2));
      },
    );

    test('cache borné : la photo la plus ancienne est retéléchargée', () async {
      final api = FakeApiClient(
        (call) => call.method == 'DOWNLOAD' ? _png : null,
      );
      final viewModel = build(api);
      final ids = [
        for (var i = 0; i <= RequestDetailViewModel.maxCachedFiles; i++)
          '01a1ef81-5001-71af-be78-${i.toString().padLeft(12, '0')}',
      ];
      for (final id in ids) {
        await viewModel.file(id);
      }
      await viewModel.file(ids.last);
      expect(api.calls, hasLength(ids.length));
      await viewModel.file(ids.first);
      expect(api.calls, hasLength(ids.length + 1));
    });

    test(
      'action déjà en cours : la photo n’est pas abandonnée en silence',
      () async {
        final comment = Completer<Object?>();
        final api = FakeApiClient(
          (call) => call.method == 'POST' && call.path.endsWith('/comments')
              ? comment.future
              : null,
        );
        final viewModel = build(api);
        final pending = viewModel.comment('Bonjour');
        expect(
          await viewModel.uploadPhoto(_png),
          RequestDetailViewModel.actionInProgress,
        );
        expect(api.calls.where((c) => c.path == _filesPath), isEmpty);
        comment.complete(apiFixture('tenant/intervention_comment'));
        await pending;
      },
    );

    test(
      'fichier qui n’est pas une image : refusé sans appel réseau',
      () async {
        final api = FakeApiClient((_) => null);
        final viewModel = build(api);
        final error = await viewModel.uploadPhoto(
          Uint8List.fromList(utf8.encode('%PDF-1.7 pas une photo')),
        );
        expect(error, RequestDetailViewModel.unsupportedPhoto);
        expect(api.calls, isEmpty);
        expect(viewModel.uploading, isFalse);
      },
    );

    test('photo trop lourde : refusée sans appel réseau', () async {
      final api = FakeApiClient((_) => null);
      final viewModel = build(api);
      final heavy = Uint8List(RequestDetailViewModel.maxPhotoBytes + 1)
        ..setAll(0, pngHeader());
      expect(
        await viewModel.uploadPhoto(heavy),
        RequestDetailViewModel.oversizedPhoto,
      );
      expect(api.calls, isEmpty);
    });

    test('envoi : multipart typé par les octets, vue du serveur', () async {
      final api = FakeApiClient(_api);
      final viewModel = build(api);
      expect(await viewModel.uploadPhoto(_png), isNull);
      final post = api.calls.single;
      expect(post.path, _filesPath);
      final form = post.body! as FormData;
      final file = form.files.single;
      expect(file.key, 'file');
      expect(file.value.filename, 'photo.png');
      expect(file.value.contentType.toString(), 'image/png');
      expect(file.value.length, _png.length);
      expect(viewModel.state.dataOrNull?.photos, hasLength(2));
      expect(viewModel.uploading, isFalse);
    });

    test('refus du serveur : message rendu, état conservé', () async {
      final api = FakeApiClient(
        (call) => call.method == 'POST'
            ? problem(422, 'files_limit', 'Nombre maximal de photos atteint.')
            : null,
      );
      final viewModel = build(api);
      expect(
        await viewModel.uploadPhoto(_png),
        'Nombre maximal de photos atteint.',
      );
      expect(viewModel.uploading, isFalse);
    });
  });

  group('Onglet Photos', () {
    testWidgets('zone de dépôt, photos du locataire et de l’équipe', (
      tester,
    ) async {
      final app = await _openPhotos(tester, size: const Size(320, 1400));
      expect(find.text('Photos'), findsOneWidget);
      expect(find.text('2 jointes'), findsOneWidget);
      expect(find.text('Ajouter'), findsOneWidget);
      expect(
        app.api.calls.where((c) => c.method == 'DOWNLOAD').map((c) => c.path),
        unorderedEquals([
          '$_filesPath/$_tenantPhoto',
          '$_filesPath/$_teamPhoto',
        ]),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('galerie : photo envoyée au serveur', (tester) async {
      final picker = FakePhotoPicker((bytes: _png, name: 'IMG_0001.png'));
      final app = await _openPhotos(tester, picker: picker);
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choisir dans la photothèque'));
      await tester.pumpAndSettle();
      expect(picker.sources, [PhotoSource.gallery]);
      final posts = app.api.calls.where((c) => c.method == 'POST').toList();
      expect(posts.single.path, _filesPath);
    });

    testWidgets('sélection annulée : rien n’est envoyé', (tester) async {
      final picker = FakePhotoPicker();
      final app = await _openPhotos(tester, picker: picker);
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prendre une photo'));
      await tester.pumpAndSettle();
      expect(picker.sources, [PhotoSource.camera]);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('format refusé : message affiché, rien n’est envoyé', (
      tester,
    ) async {
      final picker = FakePhotoPicker((
        bytes: Uint8List.fromList(utf8.encode('GIF89a')),
        name: 'anim.gif',
      ));
      final app = await _openPhotos(tester, picker: picker);
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choisir dans la photothèque'));
      await tester.pumpAndSettle();
      expect(
        find.text(RequestDetailViewModel.unsupportedPhoto),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('téléchargement en échec : reprise sur demande', (
      tester,
    ) async {
      var fail = true;
      final app = await _openPhotos(
        tester,
        handler: (call) =>
            call.method == 'DOWNLOAD' && fail ? networkFailure() : _api(call),
      );
      expect(find.text('Réessayer'), findsNWidgets(2));
      fail = false;
      await tester.tap(find.text('Réessayer').first);
      await tester.pumpAndSettle();
      expect(find.text('Réessayer'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'DOWNLOAD'), hasLength(3));
    });
  });
}
