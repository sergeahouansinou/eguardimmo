import 'dart:typed_data';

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
  Size size = const Size(390, 1400),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: handler,
  location: RouteName.tenantDocuments,
  size: size,
  textScale: textScale,
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> _openCategories(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Catégories de documents'));
  await tester.pumpAndSettle();
}

/// Ligne du menu : libellé et compteur.
String? _menuCount(WidgetTester tester, String label) {
  final row = find
      .ancestor(of: find.text(label).last, matching: find.byType(Row))
      .first;
  return tester
      .widgetList<Text>(find.descendant(of: row, matching: find.byType(Text)))
      .last
      .data;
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
  testWidgets(
    'toutes les pièces : bail, quittance, état des lieux, assurance',
    (tester) async {
      await _open(tester, size: const Size(900, 1400));
      expect(find.text('Mes documents'), findsOneWidget);
      expect(find.text('avenant-1.pdf'), findsOneWidget);
      expect(find.text('Quittance QT-2026-0001'), findsOneWidget);
      expect(find.text('État des lieux d’entrée'), findsOneWidget);
      expect(find.text('Attestation MAIF'), findsOneWidget);
      await _openCategories(tester);
      expect(_menuCount(tester, 'Tous'), '5');
      expect(_menuCount(tester, 'Assurance'), '1');
    },
  );

  testWidgets('filtre par catégorie et recherche, puis retour à tous', (
    tester,
  ) async {
    await _open(tester, size: const Size(900, 1400));
    await _openCategories(tester);
    await tester.tap(find.text('Assurance').last);
    await tester.pumpAndSettle();
    expect(find.text('Attestation MAIF'), findsOneWidget);
    expect(find.text('Quittance QT-2026-0001'), findsNothing);

    await _openCategories(tester);
    await tester.tap(find.text('Tous').last);
    await tester.pumpAndSettle();
    expect(find.text('Quittance QT-2026-0001'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'introuvable');
    await tester.pumpAndSettle();
    expect(find.text('Aucun document'), findsOneWidget);

    await _tap(tester, 'Voir tous les documents');
    expect(find.text('Quittance QT-2026-0001'), findsOneWidget);
  });

  testWidgets('sans aucune pièce : ni filtre, ni retour à tous', (
    tester,
  ) async {
    await _open(
      tester,
      handler: (call) => switch (call.path) {
        '/tenant/leases' ||
        '/tenant/rent/receipts' ||
        '/tenant/inspections' => {
          'data': <Object?>[],
          'meta': {'next_cursor': null, 'per_page': 100},
        },
        _ => _api(call),
      },
    );
    expect(
      find.text('Aucun document n’a encore été partagé avec vous.'),
      findsOneWidget,
    );
    expect(find.text('Voir tous les documents'), findsNothing);
    expect(find.byTooltip('Catégories de documents'), findsNothing);
  });

  testWidgets('toucher une ligne déroule catégorie, format, taille et date', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Format'), findsNothing);
    await _tap(tester, 'avenant-1.pdf');
    expect(find.text('Catégorie'), findsOneWidget);
    expect(find.text('Format'), findsOneWidget);
    expect(find.text('240 Ko'), findsOneWidget);
    expect(find.text('Partagé le'), findsOneWidget);
  });

  testWidgets('téléchargement : pièce du bail, quittance, état des lieux', (
    tester,
  ) async {
    final app = await _open(tester);
    await _download(tester, 'Télécharger avenant-1.pdf');
    expect(app.sharer.shared.last.fileName, 'avenant-1.pdf');
    expect(app.sharer.shared.last.mimeType, 'application/pdf');
    expect(_calls(app, '$_documents/$_amendment/download'), 1);

    await _download(tester, 'Télécharger Quittance QT-2026-0001');
    expect(app.sharer.shared.last.fileName, 'Quittance-QT-2026-0001.pdf');
    expect(_calls(app, '/tenant/rent/receipts/$_receipt/download'), 1);

    await _download(tester, 'Télécharger État des lieux d’entrée');
    expect(app.sharer.shared.last.fileName, 'Etat-des-lieux-entry.pdf');
    expect(_calls(app, '/tenant/inspections/$inspectionId/document'), 1);

    await _download(tester, 'Télécharger Attestation MAIF');
    expect(app.sharer.shared.last.fileName, 'Attestation-assurance.pdf');
    expect(
      _calls(app, '/tenant/insurance-submissions/$insuranceId/download'),
      1,
    );
  });

  testWidgets('échec de téléchargement affiché, rien n’est partagé', (
    tester,
  ) async {
    var fail = true;
    final app = await _open(
      tester,
      handler: (call) =>
          call.method == 'DOWNLOAD' && fail ? networkFailure() : _api(call),
    );
    await _download(tester, 'Télécharger Quittance QT-2026-0001');
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(app.sharer.shared, isEmpty);

    fail = false;
    await _download(tester, 'Télécharger Quittance QT-2026-0001');
    expect(find.textContaining('Connexion impossible'), findsNothing);
    expect(app.sharer.shared.single.fileName, 'Quittance-QT-2026-0001.pdf');
  });

  testWidgets('pièce sans fichier : bouton inactif, bail signé et image', (
    tester,
  ) async {
    final app = await _open(tester, handler: _signedApi);
    expect(find.textContaining('Bail signé'), findsWidgets);
    await _download(tester, 'Télécharger dpe.png');
    expect(app.sharer.shared.single.mimeType, 'image/jpeg');
    expect(app.sharer.shared.single.fileName, 'dpe.jpg');

    await _download(tester, 'Télécharger courrier.docx');
    expect(app.sharer.shared, hasLength(1));
    expect(_calls(app, '$_documents/$_signed/download'), 0);
    await _download(tester, 'Télécharger bail-signe.pdf');
    expect(_calls(app, '$_documents/$_signed/download'), 1);
  });

  testWidgets('échec du chargement : message puis reprise', (tester) async {
    var fail = true;
    await _open(
      tester,
      handler: (call) => call.path == '/tenant/inspections' && fail
          ? networkFailure()
          : _api(call),
    );
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Attestation MAIF'), findsOneWidget);
  });

  testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
    await _open(
      tester,
      handler: _signedApi,
      size: const Size(320, 640),
      textScale: 1.6,
    );
    expect(tester.takeException(), isNull);
    await _tap(tester, 'bail-signe.pdf');
    expect(tester.takeException(), isNull);
  });
}
