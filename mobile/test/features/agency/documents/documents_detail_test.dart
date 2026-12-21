import 'package:eguardimmo/core/documents/document_viewer.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/documents/models/folder_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'support/documents_api.dart';
import 'support/documents_harness.dart';

Future<(Harness, DocumentsApi)> _open(
  WidgetTester tester,
  int index, {
  DocumentsApi? server,
  String fixture = 'library_page',
}) => openDocuments(
  tester,
  server: server,
  path: RouteName.agencyDocument,
  arguments: ItemArgs(fixtureDocument(index, fixture: fixture)),
);

void main() {
  testWidgets('fiche : métadonnées, rattachement nommé, conservation', (
    tester,
  ) async {
    await _open(tester, 0);
    expect(find.text('Diagnostic électricité.pdf'), findsWidgets);
    expect(find.text('Diagnostic'), findsOneWidget);
    expect(find.text('Résidence Roy · LOT-28755'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
    expect(find.text('240 Ko'), findsOneWidget);
    expect(find.text('Analysé, sain'), findsWidgets);
    expect(find.textContaining('Jusqu’au'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('Valable pour le lot LOT-28755'), findsOneWidget);
    expect(find.text('Voir le dossier'), findsOneWidget);
    expect(find.textContaining('ne permet pas de supprimer'), findsOneWidget);
  });

  testWidgets('aperçu : le fichier est téléchargé par la route protégée', (
    tester,
  ) async {
    final api = DocumentsApi()..download = tinyPng;
    final (app, _) = await _open(tester, 0, server: api);
    await tapText(tester, 'Ouvrir l’aperçu');
    expect(find.byType(DocumentViewer), findsOneWidget);
    final calls = app.api.calls;
    expect(
      calls.where((c) => c.method == 'DOWNLOAD').single.path,
      '/org/$agencyOrgId/documents/files/$firstFileId/download',
    );
  });

  testWidgets('partage : les octets reçus vont à la feuille du système', (
    tester,
  ) async {
    final (app, _) = await _open(tester, 0);
    await tapText(tester, 'Partager ou enregistrer');
    final shared = app.sharer.shared;
    expect(shared.single.fileName, 'Diagnostic électricité.pdf');
    expect(shared.single.mimeType, 'application/pdf');
  });

  testWidgets('fichier en cours d’analyse : lecture et partage bloqués', (
    tester,
  ) async {
    await _open(tester, 1);
    expect(
      find.textContaining('sera consultable dès que l’analyse'),
      findsOneWidget,
    );
    final open = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Ouvrir l’aperçu'),
    );
    expect(open.onPressed, isNull);
    final share = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Partager ou enregistrer'),
    );
    expect(share.onPressed, isNull);
  });

  testWidgets('analyse impossible n’est pas présentée comme une infection', (
    tester,
  ) async {
    await _open(tester, 2);
    expect(
      find.textContaining('Il n’est pas considéré comme infecté'),
      findsOneWidget,
    );
    expect(find.textContaining('logiciel malveillant'), findsNothing);
  });

  testWidgets('fichier infecté : bloqué avec explication', (tester) async {
    await _open(tester, 3);
    expect(
      find.textContaining('logiciel malveillant a été détecté'),
      findsOneWidget,
    );
    final open = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Ouvrir l’aperçu'),
    );
    expect(open.onPressed, isNull);
  });

  testWidgets('archivage : confirmation, puis état renvoyé par le serveur', (
    tester,
  ) async {
    final (_, api) = await _open(tester, 0);
    await tapText(tester, 'Archiver');
    expect(find.text('Archiver ce document ?'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(api.writes, isEmpty);

    await tapText(tester, 'Archiver');
    await tester.tap(find.widgetWithText(FilledButton, 'Archiver').last);
    await tester.pumpAndSettle();
    expect(api.writes.single.method, 'POST');
    expect(
      api.writes.single.path,
      '/org/$agencyOrgId/documents/library/$firstDocumentId/archive',
    );
    expect(find.textContaining('Archivé le'), findsOneWidget);
    expect(find.text('Restaurer'), findsOneWidget);
    expect(find.text('Document archivé'), findsOneWidget);
  });

  testWidgets('restauration d’un document archivé', (tester) async {
    final api = DocumentsApi();
    await _open(tester, 0, server: api, fixture: 'library_page');
    api.archiveResult = documentsFixture('library_document_archived');
    await tapText(tester, 'Archiver');
    await tester.tap(find.widgetWithText(FilledButton, 'Archiver').last);
    await tester.pumpAndSettle();
    await tapText(tester, 'Restaurer');
    await tester.tap(find.widgetWithText(FilledButton, 'Restaurer').last);
    await tester.pumpAndSettle();
    expect(api.writes.last.method, 'DELETE');
    expect(find.text('Actif'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Document restauré'), findsOneWidget);
  });

  testWidgets('refus du serveur (403) affiché, état inchangé', (tester) async {
    final api = DocumentsApi()
      ..archiveResult = documentsProblem('problem_role_forbidden', 403);
    await _open(tester, 0, server: api);
    await tapText(tester, 'Archiver');
    await tester.tap(find.widgetWithText(FilledButton, 'Archiver').last);
    await tester.pumpAndSettle();
    expect(find.text('Votre rôle ne permet pas cette action.'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
  });

  testWidgets('comptable : aucune action d’archivage', (tester) async {
    final api = DocumentsApi()..roles = 'agency/roles_accountant';
    await _open(tester, 0, server: api);
    expect(find.text('Archiver'), findsNothing);
    expect(find.text('Ouvrir l’aperçu'), findsOneWidget);
  });

  testWidgets('« Voir le dossier » ouvre le dossier du rattachement', (
    tester,
  ) async {
    final (app, _) = await _open(tester, 0);
    await tapText(tester, 'Voir le dossier');
    expect(app.router.current.name, RouteName.agencyFolder);
    expect(
      app.router.current.arguments,
      FolderArgs(subject: fixtureDocument(0).subject!),
    );
  });

  testWidgets('sans argument valide, la route est refusée', (tester) async {
    final (app, _) = await openDocuments(
      tester,
      path: RouteName.agencyDocument,
      arguments: const ResourceArgs('x'),
    );
    expect(app.router.current.name, isNot(RouteName.agencyDocument));
  });
}
