import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/core/media/auth_image.dart';
import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/media/media_paths.dart';
import 'package:eguardimmo/core/media/media_repository.dart';
import 'package:eguardimmo/core/media/org_logo.dart';
import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/profiles/services/profiles_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

const _org = '0193d2a0-0000-7000-8000-0000000000aa';
const _logo = '/org/$_org/logo?v=f1';

Uint8List _bytes(int length) => Uint8List(length)..[0] = 1;

void main() {
  group('MediaPaths', () {
    test('logo, photo et document : chemins relatifs encodés', () {
      expect(MediaPaths.orgLogo(_org, version: 'f1'), _logo);
      expect(
        MediaPaths.unitPhoto(_org, 'u-1', 'p-1'),
        '/org/$_org/units/u-1/photos/p-1/file',
      );
      expect(
        MediaPaths.orgDocument(_org, 'd-1'),
        '/org/$_org/documents/files/d-1/download',
      );
    });

    test('un identifiant détourné est refusé', () {
      expect(() => MediaPaths.orgLogo('../x'), throwsFormatException);
      expect(
        () => MediaPaths.unitPhoto(_org, 'u?', 'p'),
        throwsFormatException,
      );
    });

    test('la version du logo vient de meta.logo', () {
      expect(MediaPaths.logoVersionOf('/api/v1/org/$_org/logo?v=abc'), 'abc');
      expect(MediaPaths.logoVersionOf(null), isNull);
      expect(MediaPaths.logoVersionOf(''), isNull);
    });
  });

  group('MediaCache', () {
    test('mémoire : les moins récemment utilisées partent d’abord', () async {
      final cache = MemoryMediaCache.limited(memoryLimitBytes: 10);
      await cache.write('a', _bytes(4));
      await cache.write('b', _bytes(4));
      cache.peek('a');
      await cache.write('c', _bytes(4));
      expect(cache.peek('b'), isNull);
      expect(cache.peek('a'), isNotNull);
      expect(cache.peek('c'), isNotNull);
      expect(cache.memoryBytes, 8);
    });

    test(
      'disque : écrit, relu après vidage mémoire, effacé par clear',
      () async {
        final base = await Directory.systemTemp.createTemp('media-test');
        addTearDown(() => base.delete(recursive: true));
        final cache = MediaCache(baseDirectory: () async => base);
        await cache.write('k', _bytes(8));
        cache.clearMemory();
        expect(cache.peek('k'), isNull);
        expect((await cache.read('k'))?.length, 8);
        await cache.clear();
        expect(await cache.read('k'), isNull);
      },
    );

    test('disque : la limite évince les plus anciens fichiers', () async {
      final base = await Directory.systemTemp.createTemp('media-test');
      addTearDown(() => base.delete(recursive: true));
      final cache = MediaCache(
        diskLimitBytes: 100,
        baseDirectory: () async => base,
      );
      for (final key in ['a', 'b', 'c', 'd']) {
        await cache.write(key, _bytes(24));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await cache.write('e', _bytes(24));
      cache.clearMemory();
      expect(await cache.read('a'), isNull);
      expect(await cache.read('e'), isNotNull);
      expect(await cache.read('d'), isNotNull);
    });
  });

  group('MediaRepository', () {
    late FakeApiClient api;
    late MediaRepository repository;

    setUp(() {
      api = FakeApiClient((call) => tinyPng);
      repository = MediaRepository(api, MemoryMediaCache())..bind('u1');
    });

    test(
      'une seule requête pour deux demandes simultanées, puis le cache',
      () async {
        await Future.wait([repository.image(_logo), repository.image(_logo)]);
        await repository.image(_logo);
        expect(api.calls.where((c) => c.method == 'DOWNLOAD'), hasLength(1));
      },
    );

    test('un autre compte ne voit pas le cache du premier', () async {
      await repository.image(_logo);
      repository.bind('u2');
      expect(repository.peekImage(_logo), isNull);
      await repository.image(_logo);
      expect(api.calls.where((c) => c.method == 'DOWNLOAD'), hasLength(2));
    });

    test('déconnecté : aucune requête', () async {
      repository.bind(null);
      await expectLater(
        repository.image(_logo),
        throwsA(isA<FileRejectedException>()),
      );
      expect(api.calls, isEmpty);
    });

    test(
      'des octets qui ne sont pas une image sont refusés et non gardés',
      () async {
        api.handler = (_) => Uint8List.fromList([1, 2, 3, 4]);
        await expectLater(
          repository.image(_logo),
          throwsA(isA<FileRejectedException>()),
        );
        expect(repository.peekImage(_logo), isNull);
      },
    );
  });

  group('profils', () {
    test('le logo annoncé par /me/profiles devient une version', () async {
      final api = FakeApiClient(
        (_) => Fixtures.profiles([
          Fixtures.organizationProfile(
            kind: 'agency',
            id: _org,
            logo: '/api/v1/org/$_org/logo?v=f9',
          ),
          Fixtures.organizationProfile(
            kind: 'individual',
            id: '0193d2a0-0000-7000-8000-0000000000ab',
          ),
        ]),
      );
      final profiles = await ProfilesService(api).fetch();
      expect(profiles[1].logoVersion, 'f9');
      expect(profiles[2].logoVersion, isNull);
    });
  });

  group('widgets', () {
    Future<FakeApiClient> pump(
      WidgetTester tester,
      Widget child, {
      Object? Function(RecordedCall)? handler,
    }) async {
      final api = FakeApiClient(handler ?? (_) => tinyPng);
      final repository = MediaRepository(api, MemoryMediaCache())..bind('u1');
      await tester.pumpWidget(
        Provider<MediaRepository>.value(
          value: repository,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(body: Center(child: child)),
          ),
        ),
      );
      return api;
    }

    testWidgets('AuthImage affiche l’image reçue avec le jeton', (
      tester,
    ) async {
      final api = await pump(
        tester,
        const AuthImage(
          path: _logo,
          semanticLabel: 'Logo',
          width: 40,
          height: 40,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
      expect(api.calls.single.path, _logo);
    });

    testWidgets('AuthImage en échec : Réessayer relance le téléchargement', (
      tester,
    ) async {
      var attempts = 0;
      final api = await pump(
        tester,
        const AuthImage(
          path: _logo,
          semanticLabel: 'Photo',
          width: 200,
          height: 200,
        ),
        handler: (_) => ++attempts == 1 ? networkFailure() : tinyPng,
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
      expect(api.calls, hasLength(2));
    });

    testWidgets('OrgLogo sans logo : initiales et aucune requête', (
      tester,
    ) async {
      final api = await pump(
        tester,
        const OrgLogo(name: 'Agence Rhône', organization: _org),
      );
      await tester.pump();
      expect(find.text('AR'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('OrgLogo en échec : retombe sur les initiales', (tester) async {
      await pump(
        tester,
        const OrgLogo(
          name: 'Agence Rhône',
          organization: _org,
          logoVersion: 'f1',
        ),
        handler: (_) => networkFailure(),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('AR'), findsOneWidget);
    });
  });
}
