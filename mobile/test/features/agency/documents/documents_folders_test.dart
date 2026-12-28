import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/documents/models/document_kinds.dart';
import 'package:eguardimmo/features/agency/documents/models/folder_models.dart';
import 'package:eguardimmo/features/agency/documents/models/library_document.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/documents_api.dart';
import 'support/documents_harness.dart';

void main() {
  testWidgets('dossiers : regroupement par rattachement avec compteurs', (
    tester,
  ) async {
    final (_, api) = await openDocuments(tester, path: RouteName.agencyFolders);
    expect(find.text('Résidence Roy · LOT-28755'), findsOneWidget);
    expect(find.text('MD-2026-0001 · SCI Delmas'), findsOneWidget);
    expect(find.text('BL-2026-76772'), findsOneWidget);
    expect(find.text('Édouard Gillet'), findsOneWidget);
    expect(find.text('1 pièce'), findsWidgets);
    expect(find.textContaining('1 document sans rattachement'), findsOneWidget);
    expect(api.libraryQueries.map((q) => q['cursor']), contains(isNotNull));
  });

  testWidgets('recherche d’un dossier par son nom', (tester) async {
    await openDocuments(tester, path: RouteName.agencyFolders);
    await tester.enterText(find.byType(TextField).first, 'gillet');
    await tester.pumpAndSettle();
    expect(find.text('Édouard Gillet'), findsOneWidget);
    expect(find.text('BL-2026-76772'), findsNothing);
  });

  testWidgets('registre indisponible : dossiers sans nom, annoncés', (
    tester,
  ) async {
    final api = DocumentsApi()
      ..overview = documentsProblem('problem_role_forbidden', 403);
    await openDocuments(tester, server: api, path: RouteName.agencyFolders);
    expect(find.textContaining('momentanément indisponibles'), findsOneWidget);
    expect(find.text('Lot · nom indisponible'), findsOneWidget);
  });

  testWidgets('ouvrir un dossier : ses pièces et le dépôt prérempli', (
    tester,
  ) async {
    final (app, api) = await openDocuments(
      tester,
      path: RouteName.agencyFolders,
    );
    await tapText(tester, 'Résidence Roy · LOT-28755');
    expect(app.router.current.name, RouteName.agencyFolder);
    expect(api.libraryQueries.last['subject_type'], 'unit');
    expect(api.libraryQueries.last['subject_id'], unitId);
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    await tester.tap(find.byTooltip('Déposer dans ce dossier'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyDocumentUpload);
    expect(
      find.textContaining('Lot · Résidence Roy · LOT-28755'),
      findsOneWidget,
    );
  });

  testWidgets(
    '« Ouvrir un dossier » : choix d’un lot puis dossier vide ouvrable',
    (tester) async {
      final (app, api) = await openDocuments(
        tester,
        path: RouteName.agencyFolders,
      );
      await tester.tap(find.byTooltip('Ouvrir un dossier'));
      await tester.pumpAndSettle();
      expect(api.searchQueries.any((q) => q['path'] == '/units'), isTrue);
      await tester.tap(find.textContaining('LOT-28755').last);
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyFolder);
    },
  );

  testWidgets('dossier ouvert directement : titre et onglet Archivés', (
    tester,
  ) async {
    final (_, api) = await openDocuments(
      tester,
      path: RouteName.agencyFolder,
      arguments: const FolderArgs(
        subject: DocumentSubject(typeKey: 'unit', id: unitId),
        label: 'Résidence Roy · LOT-28755',
      ),
    );
    expect(find.text('Résidence Roy · LOT-28755'), findsWidgets);
    await tapText(tester, 'Archivés');
    expect(api.libraryQueries.last['archived'], 1);
    expect(api.libraryQueries.last['subject_id'], unitId);
  });

  for (final width in [320.0, 375.0]) {
    testWidgets('aucun débordement à ${width.toInt()} px (accueil, dossiers)', (
      tester,
    ) async {
      await openDocuments(tester, size: Size(width, 900), textScale: 1.3);
      expect(tester.takeException(), isNull);
      await openDocuments(
        tester,
        size: Size(width, 900),
        textScale: 1.3,
        path: RouteName.agencyFolders,
      );
      expect(tester.takeException(), isNull);
      await openDocuments(
        tester,
        size: Size(width, 900),
        textScale: 1.3,
        path: RouteName.agencyDocument,
        arguments: ItemArgs(fixtureDocument(0)),
      );
      expect(tester.takeException(), isNull);
    });
  }

  test('SubjectType est connu pour les clés de la bibliothèque', () {
    expect(SubjectType.named('unit'), SubjectType.unit);
    expect(SubjectType.named('intervention'), isNull);
  });
}
