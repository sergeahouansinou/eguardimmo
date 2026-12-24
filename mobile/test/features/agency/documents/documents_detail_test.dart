import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/documents/models/folder_models.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/harness.dart';
import 'support/documents_api.dart';
import 'support/documents_harness.dart';

Future<(Harness, DocumentsApi)> _open(
  WidgetTester tester,
  int index, {
  DocumentsApi? server,
  String fixture = 'library_page',
  Size size = const Size(390, 1800),
  double textScale = 1,
}) => openDocuments(
  tester,
  server: server,
  size: size,
  textScale: textScale,
  path: RouteName.agencyDocument,
  arguments: ItemArgs(fixtureDocument(index, fixture: fixture)),
);

Finder _dialogButton(String label) =>
    find.descendant(of: find.byType(Dialog), matching: find.text(label));

AgButton _download(WidgetTester tester) =>
    tester.widget<AgButton>(find.widgetWithText(AgButton, 'Télécharger'));

void main() {
  testWidgets('fiche : aperçu, badges, métadonnées, rattachement nommé', (
    tester,
  ) async {
    await _open(tester, 0);
    expect(find.text('Document'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsWidgets);
    expect(find.text('Diagnostic'), findsOneWidget);
    expect(find.text('Analysé, sain'), findsOneWidget);
    expect(find.text('Format'), findsOneWidget);
    expect(find.text('PDF · 240 Ko'), findsOneWidget);
    expect(find.text('Résidence Roy · LOT-28755'), findsOneWidget);
    expect(find.text('18 déc. 2026'), findsWidgets);
    expect(find.text('Jusqu’au 1 juil. 2031'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('Valable pour le lot LOT-28755'), findsOneWidget);
    expect(find.text('Voir le dossier'), findsOneWidget);
    expect(find.textContaining('Page 1 sur 1'), findsOneWidget);
    expect(find.textContaining('n’est jamais supprimé'), findsOneWidget);
  });

  testWidgets('aperçu : le fichier vient de la route authentifiée', (
    tester,
  ) async {
    final (app, _) = await _open(tester, 0);
    final downloads = app.api.calls.where((c) => c.method == 'DOWNLOAD');
    expect(
      downloads.single.path,
      '/org/$agencyOrgId/documents/files/$firstFileId/download',
    );
  });

  testWidgets('télécharger : octets reçus remis à la feuille du système', (
    tester,
  ) async {
    final (app, _) = await _open(tester, 0);
    await tapText(tester, 'Télécharger');
    final shared = app.sharer.shared.single;
    expect(shared.fileName, 'Diagnostic électricité.pdf');
    expect(shared.mimeType, 'application/pdf');
    expect(
      find.text('Téléchargement lancé : Diagnostic électricité.pdf'),
      findsOneWidget,
    );
  });

  testWidgets('télécharger : échec du serveur, aucun partage', (tester) async {
    final api = DocumentsApi()
      ..download = documentsProblem('problem_role_forbidden', 403);
    final (app, _) = await _open(tester, 0, server: api);
    await tapText(tester, 'Télécharger');
    expect(app.sharer.shared, isEmpty);
    expect(find.text('Votre rôle ne permet pas cette action.'), findsWidgets);
  });

  testWidgets('partager : trois cibles, aucune ne simule un envoi', (
    tester,
  ) async {
    final (app, api) = await _open(tester, 0);
    await tapText(tester, 'Partager');
    expect(find.text('Partager le document'), findsOneWidget);
    expect(find.text('Envoyer par e-mail'), findsOneWidget);
    expect(find.text('Copier le lien sécurisé'), findsOneWidget);
    expect(find.text('Partager avec le propriétaire'), findsOneWidget);
    await tapText(tester, 'Copier le lien sécurisé');
    expect(find.textContaining('Lien sécurisé indisponible'), findsOneWidget);
    expect(api.writes, isEmpty);
    expect(app.sharer.shared, isEmpty);
  });

  testWidgets('partager : la feuille se ferme sans effet', (tester) async {
    final (app, api) = await _open(tester, 0);
    await tapText(tester, 'Partager');
    await tapText(tester, 'Fermer');
    expect(find.text('Partager le document'), findsNothing);
    expect(api.writes, isEmpty);
    expect(app.sharer.shared, isEmpty);
  });

  testWidgets('fichier en cours d’analyse : téléchargement bloqué', (
    tester,
  ) async {
    final (app, _) = await _open(tester, 1);
    expect(
      find.textContaining('sera consultable dès que l’analyse'),
      findsOneWidget,
    );
    expect(_download(tester).onPressed, isNull);
    expect(app.api.calls.where((c) => c.method == 'DOWNLOAD'), isEmpty);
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
    expect(_download(tester).onPressed, isNull);
  });

  testWidgets('fichier infecté : bloqué avec explication', (tester) async {
    final (app, _) = await _open(tester, 3);
    expect(
      find.textContaining('logiciel malveillant a été détecté'),
      findsOneWidget,
    );
    expect(_download(tester).onPressed, isNull);
    expect(app.api.calls.where((c) => c.method == 'DOWNLOAD'), isEmpty);
  });

  testWidgets('archivage : confirmation, annulation sans appel', (
    tester,
  ) async {
    final (_, api) = await _open(tester, 0);
    await tapText(tester, 'Archiver');
    expect(find.text('Archiver ce document ?'), findsOneWidget);
    expect(
      find.textContaining('conservé jusqu’au 1 juil. 2031'),
      findsOneWidget,
    );
    await tester.tap(_dialogButton('Annuler'));
    await tester.pumpAndSettle();
    expect(api.writes, isEmpty);
    expect(find.text('Archiver ce document ?'), findsNothing);
  });

  testWidgets('archivage confirmé : état renvoyé par le serveur', (
    tester,
  ) async {
    final (_, api) = await _open(tester, 0);
    await tapText(tester, 'Archiver');
    await tester.tap(_dialogButton('Archiver'));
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

  testWidgets('restauration d’un document archivé, sans confirmation', (
    tester,
  ) async {
    final (_, api) = await _open(
      tester,
      0,
      fixture: 'library_archived',
      server: DocumentsApi(),
    );
    await tapText(tester, 'Restaurer');
    expect(api.writes.single.method, 'DELETE');
    expect(
      api.writes.single.path,
      endsWith(
        '/documents/library/${fixtureDocument(0, fixture: 'library_archived').id}/archive',
      ),
    );
    expect(find.text('Document restauré'), findsOneWidget);
    expect(find.text('Archiver'), findsOneWidget);
  });

  testWidgets('refus du serveur (403) affiché, état inchangé', (tester) async {
    final api = DocumentsApi()
      ..archiveResult = documentsProblem('problem_role_forbidden', 403);
    await _open(tester, 0, server: api);
    await tapText(tester, 'Archiver');
    await tester.tap(_dialogButton('Archiver'));
    await tester.pumpAndSettle();
    expect(find.text('Votre rôle ne permet pas cette action.'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('Document archivé'), findsNothing);
  });

  testWidgets('comptable : pas d’archivage, téléchargement possible', (
    tester,
  ) async {
    final api = DocumentsApi()..roles = 'agency/roles_accountant';
    await _open(tester, 0, server: api);
    expect(find.text('Archiver'), findsNothing);
    expect(_download(tester).onPressed, isNotNull);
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

  testWidgets('sans rattachement : pas de « Voir le dossier »', (tester) async {
    await _open(tester, 1);
    expect(find.text('Sans rattachement'), findsOneWidget);
    expect(find.text('Voir le dossier'), findsNothing);
  });

  testWidgets('sans argument valide, la route est refusée', (tester) async {
    final (app, _) = await openDocuments(
      tester,
      path: RouteName.agencyDocument,
      arguments: const ResourceArgs('x'),
    );
    expect(app.router.current.name, isNot(RouteName.agencyDocument));
  });

  for (final (label, size, scale) in [
    ('320 px', const Size(320, 700), 1.0),
    ('375 px', const Size(375, 800), 1.0),
    ('texte à 200 %', const Size(390, 800), 2.0),
  ]) {
    testWidgets('aucun débordement : $label', (tester) async {
      await _open(tester, 0, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.dragFrom(const Offset(4, 500), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(find.textContaining('n’est jamais supprimé'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
