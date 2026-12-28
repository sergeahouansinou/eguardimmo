import 'dart:async';

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/documents/widgets/document_tile.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'support/documents_api.dart';
import 'support/documents_harness.dart';

Future<void> _more(WidgetTester tester, String name) async {
  final button = find.byTooltip('Actions pour $name');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _pickCategory(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Catégorie'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _applyFilters(
  WidgetTester tester, {
  String? subject,
  bool withArchived = false,
}) async {
  await tester.tap(find.byTooltip('Filtres'));
  await tester.pumpAndSettle();
  expect(find.text('Filtrer les documents'), findsOneWidget);
  if (subject != null) {
    await tester.tap(find.text(subject).last);
    await tester.pumpAndSettle();
  }
  if (withArchived) {
    await tester.tap(find.byType(AgSwitch));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Appliquer'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chargement : indicateur puis liste', (tester) async {
    final gate = Completer<Object?>();
    final api = DocumentsApi()..libraryFirst = gate.future;
    await openDocuments(tester, server: api, settle: false);
    expect(find.text('Diagnostic électricité.pdf'), findsNothing);
    gate.complete(documentsFixture('library_page'));
    await tester.pumpAndSettle();
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
  });

  testWidgets('contenu : pièces, rattachement nommé, état d’analyse', (
    tester,
  ) async {
    final (_, api) = await openDocuments(tester);
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    expect(find.text('Façade.jpg'), findsOneWidget);
    expect(find.text('Résidence Roy · LOT-28755'), findsOneWidget);
    expect(find.text('Sans rattachement'), findsOneWidget);
    expect(find.text('240 Ko · 18 déc. 2026'), findsOneWidget);
    expect(find.text('Analyse en cours'), findsOneWidget);
    expect(find.text('Non vérifié'), findsOneWidget);
    expect(find.text('Infecté'), findsOneWidget);
    expect(find.text('Afficher plus'), findsOneWidget);
    expect(find.text('Dossiers'), findsOneWidget);
    expect(find.text('Conformité et diagnostics'), findsOneWidget);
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

  testWidgets('liste vide : message dédié', (tester) async {
    final api = DocumentsApi()
      ..libraryFirst = documentsFixture('library_empty');
    await openDocuments(tester, server: api);
    expect(find.text('Aucun document'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou vos filtres.'),
      findsOneWidget,
    );
  });

  testWidgets('échec du chargement : message du serveur, puis réessai', (
    tester,
  ) async {
    final api = DocumentsApi()
      ..libraryFirst = problem(500, 'server_error', 'Panne serveur');
    await openDocuments(tester, server: api);
    expect(find.text('Panne serveur'), findsOneWidget);
    api.libraryFirst = null;
    await tapText(tester, 'Réessayer');
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    expect(find.text('Panne serveur'), findsNothing);
  });

  testWidgets('recherche sur le nom et sur le rattachement', (tester) async {
    await openDocuments(tester);
    await tester.enterText(find.byType(TextField).first, 'bail');
    await tester.pumpAndSettle();
    expect(find.text('Bail signé.pdf'), findsOneWidget);
    expect(find.text('Façade.jpg'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'roy');
    await tester.pumpAndSettle();
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    expect(find.text('Bail signé.pdf'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun document'), findsOneWidget);
  });

  testWidgets('catégories : filtre par nature, « Autres » regroupe le reste', (
    tester,
  ) async {
    await openDocuments(tester);
    await _pickCategory(tester, 'Photos');
    expect(find.text('Façade.jpg'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsNothing);
    await _pickCategory(tester, 'Autres');
    expect(find.text("Rapport d'expertise.pdf"), findsOneWidget);
    expect(find.text('Façade.jpg'), findsNothing);
    await _pickCategory(tester, 'Tous');
    expect(find.text('Façade.jpg'), findsOneWidget);
  });

  testWidgets('filtres : rattachement appliqué puis réinitialisé', (
    tester,
  ) async {
    await openDocuments(tester);
    await _applyFilters(tester, subject: 'Mandats');
    expect(find.text("Rapport d'expertise.pdf"), findsOneWidget);
    expect(find.text('Façade.jpg'), findsNothing);
    await tester.tap(find.byTooltip('Filtres actifs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Réinitialiser'));
    await tester.pumpAndSettle();
    expect(find.text('Façade.jpg'), findsOneWidget);
  });

  testWidgets('filtres : documents archivés fusionnés avec les actifs', (
    tester,
  ) async {
    final (_, api) = await openDocuments(tester);
    expect(find.text('Ancien état des lieux.pdf'), findsNothing);
    await _applyFilters(tester, withArchived: true);
    expect(find.text('Ancien état des lieux.pdf'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    expect(find.text('Archivé'), findsOneWidget);
    expect(api.libraryQueries.any((q) => q['archived'] == 1), isTrue);
  });

  testWidgets('actions : ouvrir mène à la fiche', (tester) async {
    final (app, _) = await openDocuments(tester);
    await _more(tester, 'Diagnostic électricité.pdf');
    expect(find.text('Ouvrir'), findsOneWidget);
    expect(find.text('Archiver'), findsOneWidget);
    await tapText(tester, 'Ouvrir');
    expect(app.router.current.name, RouteName.agencyDocument);
  });

  testWidgets('actions : télécharger remet les octets au système', (
    tester,
  ) async {
    final (app, _) = await openDocuments(tester);
    await _more(tester, 'Diagnostic électricité.pdf');
    await tapText(tester, 'Télécharger');
    final shared = app.sharer.shared.single;
    expect(shared.fileName, 'Diagnostic électricité.pdf');
    expect(find.textContaining('Téléchargement lancé'), findsOneWidget);
    expect(
      app.api.calls.where((c) => c.method == 'DOWNLOAD').single.path,
      '/org/$agencyOrgId/documents/files/$firstFileId/download',
    );
  });

  testWidgets('actions : fichier non analysé, téléchargement refusé', (
    tester,
  ) async {
    final (app, _) = await openDocuments(tester);
    await _more(tester, 'Façade.jpg');
    expect(find.text('Téléchargement indisponible'), findsOneWidget);
    await tapText(tester, 'Téléchargement indisponible');
    expect(
      find.text('Fichier non disponible : analyse en cours'),
      findsOneWidget,
    );
    expect(app.api.calls.where((c) => c.method == 'DOWNLOAD'), isEmpty);
    expect(app.sharer.shared, isEmpty);
  });

  testWidgets('actions : archivage sur la ligne, état renvoyé par le serveur', (
    tester,
  ) async {
    final (_, api) = await openDocuments(tester);
    await _more(tester, 'Diagnostic électricité.pdf');
    await tapText(tester, 'Archiver');
    expect(api.writes.single.method, 'POST');
    expect(
      api.writes.single.path,
      '/org/$agencyOrgId/documents/library/$firstDocumentId/archive',
    );
    expect(find.text('Document archivé'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsNothing);
  });

  testWidgets('actions : refus 403 affiché, liste inchangée', (tester) async {
    final api = DocumentsApi()
      ..archiveResult = documentsProblem('problem_role_forbidden', 403);
    await openDocuments(tester, server: api);
    await _more(tester, 'Diagnostic électricité.pdf');
    await tapText(tester, 'Archiver');
    expect(find.text('Votre rôle ne permet pas cette action.'), findsOneWidget);
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
  });

  testWidgets('actions : restauration d’un document archivé', (tester) async {
    final (_, api) = await openDocuments(tester);
    final archived =
        ((documentsFixture('library_archived')!
                        as Map<String, Object?>)['data']!
                    as List<Object?>)
                .first!
            as Map<String, Object?>;
    api.restoreResult = {
      'data': {...archived, 'archived_at': null},
    };
    await _applyFilters(tester, withArchived: true);
    await _more(tester, 'Ancien état des lieux.pdf');
    await tapText(tester, 'Restaurer');
    expect(api.writes.single.method, 'DELETE');
    expect(find.text('Document restauré'), findsOneWidget);
    expect(find.text('Archivé'), findsNothing);
  });

  testWidgets('ajout : le bouton ouvre la feuille « Ajouter un document »', (
    tester,
  ) async {
    await openDocuments(tester);
    await tester.tap(find.byTooltip('Ajouter un document'));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter un document'), findsWidgets);
    expect(find.text('Choisir un fichier'), findsOneWidget);
    await tester.tap(find.text('Ajouter').last);
    await tester.pumpAndSettle();
    expect(find.text('Sélectionnez un fichier.'), findsOneWidget);
  });

  testWidgets('rôle comptable : lecture seule, aucun ajout ni archivage', (
    tester,
  ) async {
    final api = DocumentsApi()..roles = 'agency/roles_accountant';
    await openDocuments(tester, server: api);
    expect(find.byTooltip('Ajouter un document'), findsNothing);
    expect(
      find.textContaining('Lecture seule : votre rôle ne permet pas'),
      findsOneWidget,
    );
    expect(find.text('Diagnostic électricité.pdf'), findsOneWidget);
    await _more(tester, 'Diagnostic électricité.pdf');
    expect(find.text('Archiver'), findsNothing);
    expect(find.text('Télécharger'), findsOneWidget);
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
    expect(app.router.current.name, RouteName.agencyCompliance);
  });

  group('onglet Certificats', () {
    Future<void> openTab(WidgetTester tester) async {
      await tapText(tester, 'Certificats');
    }

    testWidgets('liste triée par urgence, certificats courants seulement', (
      tester,
    ) async {
      await openDocuments(tester);
      await openTab(tester);
      expect(
        find.text('Diagnostic de performance énergétique'),
        findsOneWidget,
      );
      expect(find.text('Garantie financière'), findsOneWidget);
      expect(find.text('Carte professionnelle'), findsOneWidget);
      expect(find.text('Expiré'), findsOneWidget);
      expect(find.text('À renouveler'), findsOneWidget);
      expect(
        tester
            .getTopLeft(find.text('Diagnostic de performance énergétique'))
            .dy,
        lessThan(tester.getTopLeft(find.text('Garantie financière')).dy),
      );
      expect(find.text('Diagnostic électricité.pdf'), findsNothing);
    });

    testWidgets('filtre d’état', (tester) async {
      await openDocuments(tester);
      await openTab(tester);
      await tester.tap(find.byTooltip('État'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Valides').last);
      await tester.pumpAndSettle();
      expect(find.text('Carte professionnelle'), findsOneWidget);
      expect(find.text('Garantie financière'), findsNothing);
    });

    testWidgets('aucun certificat pour le filtre : message dédié', (
      tester,
    ) async {
      final api = DocumentsApi()
        ..certificates = apiFixture('agency/compliance/certificates_empty');
      await openDocuments(tester, server: api);
      await openTab(tester);
      expect(find.text('Aucun certificat'), findsOneWidget);
    });

    testWidgets('une ligne ouvre le certificat', (tester) async {
      final (app, _) = await openDocuments(tester);
      await openTab(tester);
      await tapText(tester, 'Garantie financière');
      expect(app.router.current.name, RouteName.agencyCertificate);
    });
  });

  testWidgets('DocumentTile : bouton d’actions avec libellé', (tester) async {
    await openDocuments(tester);
    expect(find.byType(DocumentTile), findsNWidgets(4));
    expect(find.byTooltip('Actions pour Façade.jpg'), findsOneWidget);
  });

  for (final (label, size, scale) in [
    ('320 px', const Size(320, 800), 1.0),
    ('375 px', const Size(375, 800), 1.0),
    ('texte à 200 %', const Size(390, 900), 2.0),
  ]) {
    testWidgets('aucun débordement : $label', (tester) async {
      await openDocuments(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      await _more(tester, 'Diagnostic électricité.pdf');
      expect(tester.takeException(), isNull);
    });
  }
}
