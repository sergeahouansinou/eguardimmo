import 'package:eguardimmo/features/spaces/widgets/reg_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/owner_api.dart';
import 'owner_papers_helpers.dart';

final _select = find.byTooltip('Filtrer par type de document');

Finder _option(String label) => find.descendant(
  of: find.byType(PopupMenuItem<int>),
  matching: find.text(label),
);

Finder _inList(String text) =>
    find.descendant(of: find.byType(RegGroup), matching: find.text(text));

Color _colorOf(WidgetTester tester, Finder finder) =>
    tester.widget<Text>(finder.first).style!.color!;

Future<void> _pick(WidgetTester tester, String label) async {
  await tester.tap(_select);
  await tester.pumpAndSettle();
  await tester.tap(_option(label));
  await tester.pumpAndSettle();
}

FakeHandler _documents(Object? Function() body) =>
    (call) => call.method == 'GET' && call.path == '/owner/documents'
    ? body()
    : papersApi(call);

Finder _download(String name) => find.bySemanticsLabel('Télécharger $name');

void main() {
  testWidgets('planche 205 : titre, recherche, puces, compteur et cartes', (
    tester,
  ) async {
    final app = await openDocuments(tester);
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Rechercher…'), findsOneWidget);
    expect(
      find.descendant(of: _select, matching: find.text('Tous')),
      findsOneWidget,
    );
    await tester.tap(_select);
    await tester.pumpAndSettle();
    for (final (label, count) in [
      ('Tous', 6),
      ('Mandat', 2),
      ('Relevés', 0),
      ('Fiscal', 0),
      ('Diagnostics', 2),
      ('Assurance', 1),
    ]) {
      final line = find.ancestor(
        of: _option(label),
        matching: find.byType(PopupMenuItem<int>),
      );
      expect(line, findsOneWidget, reason: label);
      expect(
        find.descendant(of: line, matching: find.text('$count')),
        findsOneWidget,
        reason: label,
      );
    }
    await tester.tap(_option('Tous'));
    await tester.pumpAndSettle();
    expect(find.text('6 documents'), findsOneWidget);
    expect(find.text('Classés par l’agence'), findsOneWidget);
    expect(find.text('Mandat de gestion M-2025-0003.pdf'), findsOneWidget);
    expect(find.text('Attestation assurance PNO 2026.pdf'), findsOneWidget);
    expect(find.text('Autre document'), findsOneWidget);
    expect(find.text('Ajouté par vous'), findsOneWidget);
    expect(find.text('·'), findsOneWidget);
    expect(find.text('PDF · 148 Ko · partagé le 9 janv. 2026'), findsOneWidget);
    expect(
      find.text('PDF · 1,2 Mo · partagé le 12 janv. 2025'),
      findsOneWidget,
    );
    expect(_inList('Autre'), findsOneWidget);
    expect(find.textContaining('bientôt'), findsNothing);
    final list = app.api.calls.firstWhere((c) => c.path == '/owner/documents');
    expect(list.query, {'agency': ownerAgencyId, 'per_page': 100});
  });

  testWidgets('planche 205 : une couleur de badge par catégorie', (
    tester,
  ) async {
    await openDocuments(tester);
    expect(_colorOf(tester, _inList('Mandat')), const Color(0xFF067647));
    expect(_colorOf(tester, _inList('Assurance')), const Color(0xFF145A6B));
    expect(_colorOf(tester, _inList('Diagnostics')), const Color(0xFF5F7176));
  });

  testWidgets('puce de catégorie : mandat et avenant, puis retour à Tous', (
    tester,
  ) async {
    await openDocuments(tester);
    await _pick(tester, 'Mandat');
    expect(find.text('2 documents'), findsOneWidget);
    expect(find.text('Avenant n° 1 au mandat M-2025-0003.pdf'), findsOneWidget);
    expect(find.text('Mandat de gestion M-2025-0003.pdf'), findsOneWidget);
    expect(find.text('DPE · T3 Limeil-Brévannes.pdf'), findsNothing);

    await _pick(tester, 'Diagnostics');
    expect(find.text('2 documents'), findsOneWidget);
    expect(find.text('DPE · T3 Limeil-Brévannes.pdf'), findsOneWidget);

    await _pick(tester, 'Assurance');
    expect(find.text('1 document'), findsOneWidget);

    await _pick(tester, 'Tous');
    expect(find.text('6 documents'), findsOneWidget);
  });

  testWidgets('catégorie sans pièce : état vide de la planche', (tester) async {
    await openDocuments(tester);
    await _pick(tester, 'Relevés');
    expect(find.text('0 document'), findsOneWidget);
    expect(find.text('Aucun document trouvé'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou le type de document.'),
      findsOneWidget,
    );
    expect(find.byType(RegGroup), findsNothing);
  });

  testWidgets('recherche : filtre sur le nom, sans tenir compte de la casse', (
    tester,
  ) async {
    await openDocuments(tester);
    await tester.enterText(find.byType(TextField), 'dpe');
    await tester.pumpAndSettle();
    expect(find.text('1 document'), findsOneWidget);
    expect(find.text('DPE · T3 Limeil-Brévannes.pdf'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('0 document'), findsOneWidget);
    expect(find.text('Aucun document trouvé'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('6 documents'), findsOneWidget);
  });

  testWidgets('aucune pièce partagée : message distinct du filtre vide', (
    tester,
  ) async {
    await openDocuments(
      tester,
      handler: _documents(
        () => {
          'data': <Object?>[],
          'links': {'first': null, 'last': null, 'prev': null, 'next': null},
          'meta': {
            'path': 'https://api.eguardimmo.test/api/v1/owner/documents',
            'per_page': 100,
            'next_cursor': null,
            'prev_cursor': null,
          },
        },
      ),
    );
    expect(find.text('Aucun document partagé'), findsOneWidget);
    expect(
      find.text('L’agence n’a pas encore partagé de document avec vous.'),
      findsOneWidget,
    );
    expect(find.text('0 document'), findsOneWidget);
  });

  testWidgets('échec réseau : message et Réessayer', (tester) async {
    var failing = true;
    await openDocuments(
      tester,
      handler: _documents(
        () => failing ? networkFailure() : apiFixture('owner/papers_documents'),
      ),
    );
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(find.text('6 documents'), findsNothing);

    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('6 documents'), findsOneWidget);
  });

  testWidgets('téléchargement : octets du serveur remis au partage', (
    tester,
  ) async {
    final app = await openDocuments(tester);
    await tester.tap(_download('Attestation assurance PNO 2026.pdf'));
    await tester.pump();
    await tester.pump();
    final call = app.api.calls.singleWhere((c) => c.method == 'DOWNLOAD');
    expect(call.path, '/owner/documents/$insuranceDocument/download');
    expect(call.body, {'application/pdf'});
    expect(app.sharer.shared, hasLength(1));
    expect(
      app.sharer.shared.single.fileName,
      'Attestation assurance PNO 2026.pdf',
    );
    expect(app.sharer.shared.single.mimeType, 'application/pdf');
    expect(app.sharer.shared.single.bytes, pdfBytes);
    expect(
      find.text('Téléchargement lancé : Attestation assurance PNO 2026.pdf'),
      findsOneWidget,
    );
  });

  testWidgets(
    'téléchargement refusé par le serveur : message d’avertissement',
    (tester) async {
      final app = await openDocuments(
        tester,
        handler: (call) => call.method == 'DOWNLOAD'
            ? problem(404, 'owner_document_not_found', 'Document introuvable.')
            : papersApi(call),
      );
      await tester.tap(_download('Attestation assurance PNO 2026.pdf'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Document introuvable.'), findsOneWidget);
      expect(app.sharer.shared, isEmpty);
    },
  );

  testWidgets('pièce sans type de fichier : jamais téléchargée à l’aveugle', (
    tester,
  ) async {
    final app = await openDocuments(tester);
    await tester.tap(_download('Autre document'));
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Ce document ne peut pas être ouvert dans l’application.'),
      findsOneWidget,
    );
    expect(app.api.calls.where((c) => c.method == 'DOWNLOAD'), isEmpty);
    expect(app.sharer.shared, isEmpty);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await openDocuments(tester, size: Size(width, 900), textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.byType(RegGroup), findsOneWidget);
    });
  }
}
