import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/documents_api.dart';
import 'support/documents_harness.dart';

Future<void> _chooseFilter(WidgetTester tester, String label) async {
  await tester.tap(find.textContaining('Affichage'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(AppSheet), matching: find.text(label)).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Terminé'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('accueil : pièces, état d’analyse et compteurs du registre', (
    tester,
  ) async {
    final (_, api) = await openDocuments(tester);
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    expect(find.text('Façade.jpg'), findsOneWidget);
    expect(find.text('Analysé, sain'), findsOneWidget);
    expect(find.text('Analyse en cours'), findsOneWidget);
    expect(find.text('Analyse impossible'), findsOneWidget);
    expect(find.text('Infecté'), findsOneWidget);
    expect(find.text('Actifs · 5'), findsOneWidget);
    expect(find.text('Archivés · 1'), findsOneWidget);
    expect(find.textContaining('Résidence Roy · LOT-28755'), findsOneWidget);
    expect(find.text('Déposer une pièce'), findsOneWidget);
    expect(find.text('Afficher plus'), findsOneWidget);
    expect(api.libraryQueries.single['per_page'], 100);
    expect(api.libraryQueries.single.containsKey('archived'), isFalse);
  });

  testWidgets('« Afficher plus » charge la page suivante par curseur', (
    tester,
  ) async {
    final (_, api) = await openDocuments(tester);
    expect(find.text('Devis plomberie.pdf'), findsNothing);
    await tapText(tester, 'Afficher plus');
    expect(find.text('Devis plomberie.pdf'), findsOneWidget);
    expect(find.text('Afficher plus'), findsNothing);
    expect(
      api.libraryQueries.last['cursor'],
      'eyJpZCI6IjAxYTFlZjgyLTAwMDEiLCJfcG9pbnRzVG9OZXh0SXRlbXMiOnRydWV9',
    );
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
  });

  testWidgets(
    'échec de la page suivante : message et reprise, liste conservée',
    (tester) async {
      final api = DocumentsApi()..librarySecond = networkFailure();
      await openDocuments(tester, server: api);
      await tapText(tester, 'Afficher plus');
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
      api.librarySecond = null;
      await tapText(tester, 'Réessayer');
      expect(find.text('Devis plomberie.pdf'), findsOneWidget);
    },
  );

  testWidgets('onglet Archivés : appel archived=1 et pièce archivée', (
    tester,
  ) async {
    final (_, api) = await openDocuments(tester);
    await tapText(tester, 'Archivés · 1');
    expect(api.libraryQueries.last['archived'], 1);
    expect(find.text('Ancien état des lieux.pdf'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsNothing);
    expect(find.text('Archivé'), findsOneWidget);
  });

  testWidgets('filtre par nature et recherche sur le nom', (tester) async {
    await openDocuments(tester);
    await _chooseFilter(tester, 'Photo');
    expect(find.text('Façade.jpg'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsNothing);

    await tester.tap(find.text('Tout effacer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'bail');
    await tester.pumpAndSettle();
    expect(find.text('Bail signé.pdf'), findsOneWidget);
    expect(find.text('Façade.jpg'), findsNothing);
    expect(
      find.textContaining('Recherche et filtres appliqués aux 4 éléments'),
      findsOneWidget,
    );
  });

  testWidgets('filtre par rattachement et par analyse', (tester) async {
    await openDocuments(tester);
    await _chooseFilter(tester, 'Aucun rattachement');
    expect(find.text('Façade.jpg'), findsOneWidget);
    expect(find.text('Bail signé.pdf'), findsNothing);
    await tester.tap(find.text('Tout effacer'));
    await tester.pumpAndSettle();
    await _chooseFilter(tester, 'Infecté');
    expect(find.text("Rapport d'expertise.pdf"), findsOneWidget);
    expect(find.text('Façade.jpg'), findsNothing);
  });

  testWidgets('tri par nom et mode compact mémorisés', (tester) async {
    await openDocuments(tester);
    await tester.tap(find.textContaining('Affichage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compact'));
    await tester.tap(find.text('Nom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('De Z à A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    final names = [
      for (final name in [
        'Bail signé.pdf',
        'Diagnostic électricité.pdf',
        'Façade.jpg',
        "Rapport d'expertise.pdf",
      ])
        tester.getTopLeft(find.text(name)).dy.toDouble(),
    ];
    expect(names, orderedEquals([...names]..sort()));
    expect(find.text('Analyse impossible'), findsOneWidget);

    await openDocuments(
      tester,
      preferences: const {
        'affichage.agence.documents':
            '{"mode":"compact","sort":"nom","ascending":true,"filters":{}}',
      },
    );
    expect(find.text('Affichage · 2'), findsOneWidget);
  });

  testWidgets('liste vide et échec du chargement', (tester) async {
    final api = DocumentsApi()
      ..libraryFirst = documentsFixture('library_empty');
    await openDocuments(tester, server: api);
    expect(find.text('Aucun document pour le moment.'), findsOneWidget);

    final failing = DocumentsApi()
      ..libraryFirst = problem(500, 'server_error', 'Panne serveur');
    await openDocuments(tester, server: failing);
    expect(find.text('Panne serveur'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    failing.libraryFirst = null;
    await tapText(tester, 'Réessayer');
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
  });

  testWidgets('rôle comptable : lecture seule, aucun dépôt', (tester) async {
    final api = DocumentsApi()..roles = 'agency/roles_accountant';
    await openDocuments(tester, server: api);
    expect(find.text('Déposer une pièce'), findsNothing);
    expect(
      find.textContaining('Lecture seule : votre rôle ne permet pas'),
      findsOneWidget,
    );
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
  });

  testWidgets('registre indisponible : libellés manquants signalés', (
    tester,
  ) async {
    final api = DocumentsApi()
      ..overview = problem(403, 'role_forbidden', 'Action réservée');
    await openDocuments(tester, server: api);
    expect(
      find.textContaining('Noms des rattachements indisponibles'),
      findsOneWidget,
    );
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    expect(find.textContaining('Résidence Roy'), findsNothing);
  });

  testWidgets('une ligne ouvre la fiche, « Dossiers » ouvre les dossiers', (
    tester,
  ) async {
    final (app, _) = await openDocuments(tester);
    await tapText(tester, 'Diagnostic électricité.pdf');
    expect(app.router.current.name, RouteName.agencyDocument);
    app.router.pop();
    await tester.pumpAndSettle();
    await tapText(tester, 'Dossiers');
    expect(app.router.current, const AppLocation(RouteName.agencyFolders));
  });

  testWidgets('point d’entrée Conformité et diagnostics', (tester) async {
    final (app, _) = await openDocuments(tester);
    await tapText(tester, 'Conformité et diagnostics');
    expect(app.router.current.name, isNot(RouteName.agencyDocumentsHome));
  });
}
