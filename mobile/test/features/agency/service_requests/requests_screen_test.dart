import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'requests_harness.dart';

void main() {
  testWidgets('liste : cartes, badges, lot et date', (tester) async {
    await openRequests(tester, listRoute);
    for (final text in [
      'Demandes de service',
      'Demandes',
      'Stats',
      'Fuite sous l\'évier',
      'INT-2026-0001',
      'Signalée',
      'Qualifiée',
      'En cours',
      'Terminée',
      'Clôturée',
      'Sans suite',
      'Annulée',
      'Plomberie',
      'Urgente',
      'LOT-61222',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.byTooltip('Nouvelle demande'), findsOneWidget);
    expect(find.byTooltip('Filtres'), findsOneWidget);
  });

  testWidgets('filtre de statut : Signalées ne garde que les signalées', (
    tester,
  ) async {
    await openRequests(tester, listRoute);
    await tapText(tester, 'Tout');
    await tapText(tester, 'Signalées');
    expect(find.text('Fuite sous l\'évier'), findsOneWidget);
    expect(find.text('Interphone muet'), findsNothing);
    await tapText(tester, 'Signalées');
    await tapText(tester, 'Sans suite');
    expect(find.text('Volet roulant bloqué'), findsOneWidget);
    expect(find.text('Doublon fuite'), findsOneWidget);
    expect(find.text('Fuite sous l\'évier'), findsNothing);
  });

  testWidgets('recherche : objet, lot et référence', (tester) async {
    await openRequests(tester, listRoute);
    await tester.enterText(find.byType(EditableText).first, 'interphone');
    await tester.pumpAndSettle();
    expect(find.text('Interphone muet'), findsOneWidget);
    expect(find.text('Chaudière en panne'), findsNothing);
    await tester.enterText(find.byType(EditableText).first, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucune demande trouvée'), findsOneWidget);
    expect(
      find.text('Changez de filtre ou créez une demande.'),
      findsOneWidget,
    );
  });

  testWidgets('filtres avancés : priorité urgente puis échéance dépassée', (
    tester,
  ) async {
    await openRequests(tester, listRoute);
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    expect(find.text('Filtrer les demandes'), findsOneWidget);
    await tester.tap(find.text('Urgente').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(find.text('Interphone muet'), findsOneWidget);
    expect(find.text('Chaudière en panne'), findsOneWidget);
    expect(find.text('Fuite sous l\'évier'), findsNothing);

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toutes'));
    await tester.tap(find.byType(PlancheSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(find.text('Chaudière en panne'), findsOneWidget);
    expect(find.text('Prise électrique HS'), findsOneWidget);
    expect(find.text('Fuite sous l\'évier'), findsNothing);

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Réinitialiser'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(find.text('Fuite sous l\'évier'), findsOneWidget);
  });

  testWidgets('stats : chiffres clés, délai moyen, mois et natures', (
    tester,
  ) async {
    await openRequests(tester, listRoute);
    await tapText(tester, 'Stats');
    for (final text in [
      'Signalées',
      'En cours',
      'Terminées',
      'Taux de résolution',
      'Temps moyen de résolution',
      'Par nature',
      'Plomberie',
      'Mois précédent · 7 demandes',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.textContaining('Ce mois · '), findsOneWidget);
    expect(find.byTooltip('Nouvelle demande'), findsNothing);
  });

  testWidgets('liste vide : message centré sans cadre', (tester) async {
    final server = RequestsApi()..list = 'list_empty';
    await openRequests(tester, listRoute, server: server);
    expect(find.text('Aucune demande trouvée'), findsOneWidget);
  });

  testWidgets('erreur réseau : Réessayer recharge la liste', (tester) async {
    final server = RequestsApi()
      ..script['GET /catalog/vocabularies/intervention_nature/terms'] = [
        networkFailure(),
        networkFailure(),
      ];
    await openRequests(tester, listRoute, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('Fuite sous l\'évier'), findsOneWidget);
  });

  testWidgets('une demande ouvre sa fiche', (tester) async {
    await openRequests(tester, listRoute);
    await tapText(tester, 'Fuite sous l\'évier');
    expect(find.text('Détail demande'), findsOneWidget);
    expect(find.text('Qualifier la demande'), findsOneWidget);
  });

  testWidgets('comptable : lecture seule, pas de création', (tester) async {
    final server = RequestsApi()..roles = 'agency/roles_accountant';
    await openRequests(tester, listRoute, server: server);
    expect(find.text('Fuite sous l\'évier'), findsOneWidget);
    expect(find.byTooltip('Nouvelle demande'), findsNothing);
  });

  for (final (size, scale) in [
    (const Size(375, 1600), 1.0),
    (const Size(320, 1600), 1.0),
    (const Size(320, 1600), 2.0),
  ]) {
    testWidgets('aucun débordement à ${size.width.toInt()} px ×$scale', (
      tester,
    ) async {
      await openRequests(tester, listRoute, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Stats');
      expect(tester.takeException(), isNull);
    });
  }
}
