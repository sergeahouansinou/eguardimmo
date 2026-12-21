import 'dart:io';

import 'package:eguardimmo/core/documents/document_viewer.dart';
import 'package:eguardimmo/core/documents/pdf_preview.dart';
import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/media/image_viewer.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fakes.dart';

final _pdf = Uint8List.fromList('%PDF-1.7\n%fake'.codeUnits);

class FakePdfRenderer({final int pages = 3}) extends PdfRenderer {
  final List<int> rendered = [];
  int closed = 0;

  @override
  Future<PdfFile> open(Uint8List bytes) async => PdfFile(
    path: '/fake.pdf',
    pageCount: pages,
    pageSizes: List.filled(pages, const Size(595, 842)),
  );

  @override
  Future<Uint8List> renderPage(
    PdfFile pdf,
    int page, {
    required int width,
  }) async {
    rendered.add(page);
    return tinyPng;
  }

  @override
  Future<void> close(PdfFile pdf) async => closed++;
}

void main() {
  group('PdfRenderer', () {
    const channel = MethodChannel(PdfRenderer.channelName);
    late Directory base;
    late PdfRenderer renderer;
    late List<MethodCall> calls;
    Object? Function(MethodCall) answer = (_) => null;

    setUp(() async {
      base = await Directory.systemTemp.createTemp('pdf-test');
      calls = [];
      answer = (call) => {
        'pages': 2,
        'sizes': [
          [595.0, 842.0],
          [842.0, 595.0],
        ],
      };
      renderer = PdfRenderer(temporaryDirectory: () async => base);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return answer(call);
          });
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await base.delete(recursive: true);
    });

    test('ouvre un PDF : copie privée, nombre et tailles des pages', () async {
      final pdf = await renderer.open(_pdf);
      expect(pdf.pageCount, 2);
      expect(pdf.pageSizes.last, const Size(842, 595));
      expect(pdf.path, startsWith('${base.path}/${PdfRenderer.folderName}/'));
      expect(File(pdf.path).existsSync(), isTrue);
      await renderer.close(pdf);
      expect(File(pdf.path).existsSync(), isFalse);
    });

    test('rend une page à la largeur demandée', () async {
      answer = (call) => call.method == 'info'
          ? {
              'pages': 1,
              'sizes': [
                [1.0, 1.0],
              ],
            }
          : tinyPng;
      final pdf = await renderer.open(_pdf);
      final page = await renderer.renderPage(pdf, 0, width: 800);
      expect(page, tinyPng);
      expect(calls.last.arguments, {'path': pdf.path, 'page': 0, 'width': 800});
    });

    test('un contenu qui n’est pas un PDF n’atteint jamais le natif', () async {
      await expectLater(
        renderer.open(Uint8List.fromList('<html>pas un pdf</html>'.codeUnits)),
        throwsA(isA<FileRejectedException>()),
      );
      expect(calls, isEmpty);
    });

    test('document protégé : message dédié et copie effacée', () async {
      answer = (_) => throw PlatformException(code: 'locked');
      await expectLater(
        renderer.open(_pdf),
        throwsA(
          isA<FileRejectedException>().having(
            (e) => e.message,
            'message',
            PdfRenderer.locked,
          ),
        ),
      );
      expect(
        Directory('${base.path}/${PdfRenderer.folderName}').listSync(),
        isEmpty,
      );
    });

    test('réponse sans page : refusé', () async {
      answer = (_) => {'pages': 0, 'sizes': <Object?>[]};
      await expectLater(
        renderer.open(_pdf),
        throwsA(isA<FileRejectedException>()),
      );
    });
  });

  group('aperçu et visionneuse', () {
    late FakePdfRenderer renderer;
    late FakeFileSharer sharer;

    Future<void> pump(WidgetTester tester, Widget child) async {
      renderer = FakePdfRenderer();
      sharer = FakeFileSharer();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<PdfRenderer>.value(value: renderer),
            Provider<FileSharer>.value(value: sharer),
          ],
          child: MaterialApp(theme: AppTheme.light(), home: child),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('PdfPreview : pages, numéro courant et zoom par paliers', (
      tester,
    ) async {
      await pump(tester, Scaffold(body: PdfPreview(bytes: _pdf)));
      expect(find.text('Page 1 sur 3'), findsOneWidget);
      expect(find.text('100 %'), findsOneWidget);
      expect(renderer.rendered, contains(0));

      await tester.tap(find.byTooltip('Agrandir le zoom'));
      await tester.pump();
      expect(find.text('150 %'), findsOneWidget);
      await tester.tap(find.byTooltip('Réduire le zoom'));
      await tester.pump();
      expect(find.text('100 %'), findsOneWidget);
      final out = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.remove_rounded),
      );
      expect(out.onPressed, isNull);
    });

    testWidgets('PdfPreview : la copie est rendue au démontage', (
      tester,
    ) async {
      await pump(tester, Scaffold(body: PdfPreview(bytes: _pdf)));
      await tester.pumpWidget(const SizedBox());
      expect(renderer.closed, 1);
    });

    testWidgets('visionneuse : un PDF s’ouvre en aperçu et se partage', (
      tester,
    ) async {
      await pump(
        tester,
        DocumentViewer(
          title: 'Quittance mars',
          load: () async => DownloadedFile(
            bytes: _pdf,
            contentType: 'application/pdf',
            fileName: 'quittance',
          ),
        ),
      );
      expect(find.byType(PdfPreview), findsOneWidget);
      await tester.tap(find.byTooltip('Partager ou enregistrer'));
      await tester.pump();
      expect(sharer.shared.single.fileName, 'quittance.pdf');
      expect(sharer.shared.single.mimeType, 'application/pdf');
    });

    testWidgets('visionneuse : une image s’affiche zoomable', (tester) async {
      await pump(
        tester,
        DocumentViewer(
          title: 'Photo',
          load: () async =>
              DownloadedFile(bytes: tinyPng, contentType: 'image/png'),
        ),
      );
      expect(find.byType(ZoomableImage), findsOneWidget);
    });

    testWidgets('visionneuse : autre type, partage ou enregistrement', (
      tester,
    ) async {
      await pump(
        tester,
        DocumentViewer(
          title: 'Archive',
          fileName: 'releves.zip',
          load: () async => DownloadedFile(
            bytes: Uint8List.fromList([80, 75, 3, 4, 1, 2, 3, 4, 5]),
            contentType: 'application/zip',
          ),
        ),
      );
      expect(
        find.text('Ce type de fichier ne s’affiche pas dans l’application.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Partager ou enregistrer'));
      await tester.pump();
      expect(sharer.shared.single.fileName, 'releves.zip');
    });

    testWidgets('visionneuse : échec réseau puis reprise', (tester) async {
      var attempts = 0;
      await pump(
        tester,
        DocumentViewer(
          title: 'Facture',
          load: () async {
            if (++attempts == 1) throw networkFailure();
            return DownloadedFile(bytes: _pdf, contentType: 'application/pdf');
          },
        ),
      );
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(PdfPreview), findsOneWidget);
    });
  });
}
