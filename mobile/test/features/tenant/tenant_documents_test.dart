import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _documents = '/tenant/leases/$tenantLeaseId/documents';
const _amendment = '01a1ef81-5200-7000-8000-00000000d001';
const _signed = '01a1ef81-5200-7000-8000-00000000d000';
const _receipt = '01a1e955-00c8-71a7-87d5-44f903e62d32';
const _noticePath = '/tenant/rent/installments/$installmentId/notice/download';
const _receiptPath = '/tenant/rent/receipts/$_receipt/download';
final _pdf = Uint8List.fromList('%PDF-1.7 doc'.codeUnits);

Object? _api(RecordedCall call) => switch ((call.method, call.path)) {
  ('DOWNLOAD', _) => _pdf,
  _ => tenantApi(call),
};

Object? _signedApi(RecordedCall call) => call.path == _documents
    ? apiFixture('tenant/lease_documents_signed')
    : _api(call);

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = _api,
  Size size = const Size(390, 1200),
}) => pumpApp(
  tester,
  handler: handler,
  location: RouteName.tenantDocuments,
  size: size,
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _download(WidgetTester tester, String label) async {
  final semantics = tester.ensureSemantics();
  await tester.pump();
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
  semantics.dispose();
}

int _calls(Harness app, String path) =>
    app.api.calls.where((c) => c.method == 'DOWNLOAD' && c.path == path).length;

void main() {
  testWidgets('bail : pièce téléchargée, pièce sans fichier sans bouton', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(find.text('Bail BL-2026-76772'), findsOneWidget);
    expect(find.text('Avenant'), findsOneWidget);
    expect(find.text('Attestation'), findsOneWidget);
    expect(find.text('Fichier indisponible'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
    expect(find.textContaining('pas encore disponible'), findsNothing);

    await _download(tester, 'Télécharger : Avenant');
    final shared = app.sharer.shared.single;
    expect(shared.fileName, 'avenant-1.pdf');
    expect(shared.mimeType, 'application/pdf');
    expect(shared.bytes, _pdf);
    expect(_calls(app, '$_documents/$_amendment/download'), 1);
  });

  testWidgets(
    'bail signé en tête, image ouverte, format bureautique renvoyé au web',
    (tester) async {
      final app = await _open(tester, handler: _signedApi);
      expect(find.text('Bail signé'), findsOneWidget);
      expect(find.text('Image'), findsOneWidget);
      expect(
        find.textContaining('à consulter sur votre espace web'),
        findsOneWidget,
      );
      expect(find.text('PDF'), findsOneWidget);

      await _download(tester, 'Télécharger : Diagnostic');
      expect(app.sharer.shared.single.mimeType, 'image/jpeg');
      expect(app.sharer.shared.single.fileName, 'dpe.jpg');
      expect(app.api.calls.lastWhere((c) => c.method == 'DOWNLOAD').body, {
        'image/jpeg',
      });

      await _download(tester, 'Télécharger : Bail signé');
      expect(_calls(app, '$_documents/$_signed/download'), 1);
    },
  );

  testWidgets('avis : liste des avis émis, PDF partagé', (tester) async {
    final app = await _open(tester);
    await _tap(tester, 'Avis');
    expect(find.text('Avis AV-2026-0001'), findsOneWidget);

    await _download(tester, 'Télécharger l’avis AV-2026-0001 (PDF)');
    expect(app.sharer.shared.single.fileName, 'Avis-AV-2026-0001.pdf');
    expect(_calls(app, _noticePath), 1);
  });

  testWidgets('quittances : PDF partagé, échec affiché sans partage', (
    tester,
  ) async {
    var fail = true;
    final app = await _open(
      tester,
      handler: (call) =>
          call.method == 'DOWNLOAD' && fail ? networkFailure() : _api(call),
    );
    await _tap(tester, 'Quittances');
    expect(find.text('Quittance QT-2026-0001'), findsOneWidget);

    const label = 'Télécharger la quittance QT-2026-0001 (PDF)';
    await _download(tester, label);
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(app.sharer.shared, isEmpty);

    fail = false;
    await _download(tester, label);
    expect(find.textContaining('Connexion impossible'), findsNothing);
    expect(app.sharer.shared.single.fileName, 'Quittance-QT-2026-0001.pdf');
    expect(_calls(app, _receiptPath), 2);
  });

  testWidgets('loyers : « Avis et quittances » ouvre l’onglet des avis', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _api,
      location: RouteName.tenantRent,
      size: const Size(390, 1200),
    );
    await _tap(tester, 'Avis et quittances');
    expect(app.router.current, const AppLocation(RouteName.tenantDocuments, 1));
    expect(find.text('Avis AV-2026-0001'), findsOneWidget);
  });

  testWidgets('documents à 320 px et texte agrandi : aucun débordement', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _signedApi,
      location: RouteName.tenantDocuments,
      size: const Size(320, 640),
      textScale: 1.6,
    );
    for (final tab in ['Avis', 'Quittances']) {
      await _tap(tester, tab);
      expect(tester.takeException(), isNull);
    }
  });
}
