import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

const _createdId = '01a1ef81-6000-7000-8000-000000000009';

Future<(Harness, MandatesApi)> _openForm(
  WidgetTester tester, {
  MandatesApi? server,
  Size size = const Size(390, 4200),
  double textScale = 1,
}) => openMandates(
  tester,
  server: server,
  route: RouteName.agencyMandateNew,
  size: size,
  textScale: textScale,
);

Future<void> _fillValid(WidgetTester tester) async {
  await tapText(tester, 'Choisir le propriétaire');
  await tapText(tester, 'SCI Delmas');
  await tapText(tester, 'Gestion');
  await pickToday(tester);
  await pickToday(tester);
  await tapText(tester, 'Ajouter un bien');
  await tapText(tester, 'Résidence Roy · LOT-28755');
}

Finder _rateField() => find.byWidgetPredicate(
  (widget) => widget is TextFormField && widget.controller?.text == '8',
);

void main() {
  testWidgets('la création préremplit les honoraires par défaut de l’agence', (
    tester,
  ) async {
    await _openForm(tester);
    expect(find.text('Honoraires de gestion'), findsOneWidget);
    expect(find.text('Devise : EUR'), findsOneWidget);
    expect(_rateField(), findsOneWidget);
  });

  testWidgets('sans honoraires par défaut, le formulaire s’ouvre vide', (
    tester,
  ) async {
    final server = MandatesApi()
      ..script['GET /mandates/term-defaults'] = [
        mandatesProblem('problem_term_defaults_missing', 404),
      ];
    await _openForm(tester, server: server);
    expect(find.text('Honoraires de gestion'), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);
  });

  testWidgets(
    'un formulaire vide signale chaque champ manquant sans rien envoyer',
    (tester) async {
      final server = MandatesApi();
      await _openForm(tester, server: server);
      await tapText(tester, 'Créer le mandat');
      expect(find.text('Choisissez le mandant.'), findsOneWidget);
      expect(find.text('Choisissez le type de mandat.'), findsOneWidget);
      expect(find.text('Indiquez la date de début.'), findsOneWidget);
      expect(find.text('Indiquez la date de fin.'), findsOneWidget);
      expect(find.text('Ajoutez au moins un bien.'), findsOneWidget);
      expect(find.text('Corrigez les champs signalés.'), findsOneWidget);
      expect(server.writes, isEmpty);
    },
  );

  testWidgets('une saisie valide crée le mandat puis ouvre sa fiche', (
    tester,
  ) async {
    final server = MandatesApi()
      ..detail = mandatesFixture('created')
      ..mandateId = _createdId;
    final (app, _) = await _openForm(tester, server: server);
    await _fillValid(tester);
    await tapText(tester, 'Créer le mandat');
    final body = server.bodyOf(server.writes.single);
    final today = Formatters.isoDate(DateTime.now());
    expect(server.writes.single.method, 'POST');
    expect(server.writes.single.path, endsWith('/mandates'));
    expect(body['mandant_party_id'], mandantId);
    expect(
      body['mandate_type_term_id'],
      '01a1ef81-4f20-7000-8000-0000000000e2',
    );
    expect(body['starts_on'], today);
    expect(body['currency'], 'EUR');
    expect(body['units'], [
      {'unit_id': unitId},
    ]);
    final terms = body['terms']! as Map<String, Object?>;
    expect(terms['fee_basis_points'], 800);
    expect(terms['fee_minimum_amount'], 2000);
    expect(app.router.current.name, RouteName.agencyMandate);
    expect(app.router.current.arguments, const ResourceArgs(_createdId));
  });

  testWidgets('les erreurs 422 du serveur s’affichent sous chaque champ', (
    tester,
  ) async {
    final server = MandatesApi()
      ..script['POST /mandates'] = [mandatesProblem('problem_validation', 422)];
    await _openForm(tester, server: server);
    await _fillValid(tester);
    await tapText(tester, 'Créer le mandat');
    expect(
      find.text('La date de début est postérieure à la fin.'),
      findsOneWidget,
    );
    expect(
      find.text('Le taux doit être compris entre 0 et 100 %.'),
      findsOneWidget,
    );
    expect(find.text('Corrigez les champs signalés.'), findsOneWidget);
    expect(server.writes, hasLength(1));
    await tapText(tester, 'Créer le mandat');
    expect(server.writes, hasLength(2));
  });

  testWidgets('une panne réseau garde la saisie et affiche le message', (
    tester,
  ) async {
    final server = MandatesApi()..script['POST /mandates'] = [networkFailure()];
    final (app, _) = await _openForm(tester, server: server);
    await _fillValid(tester);
    await tapText(tester, 'Créer le mandat');
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(find.text('SCI Delmas'), findsOneWidget);
    expect(app.router.current.name, RouteName.agencyMandateNew);
  });

  testWidgets('le taux hors bornes est refusé côté client', (tester) async {
    final server = MandatesApi();
    await _openForm(tester, server: server);
    await _fillValid(tester);
    await tester.enterText(_rateField(), '150');
    await tapText(tester, 'Créer le mandat');
    expect(find.text('Corrigez les champs signalés.'), findsOneWidget);
    expect(server.writes, isEmpty);
  });

  testWidgets(
    'modifier un brouillon charge ses valeurs et envoie la lock_version',
    (tester) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandates(
        tester,
        server: server,
        route: RouteName.agencyMandateNew,
        arguments: const ResourceArgs(draftId),
        size: const Size(390, 4200),
      );
      expect(find.text('Édouard Gillet'), findsOneWidget);
      expect(find.text('Enregistrer les modifications'), findsOneWidget);
      await tapText(tester, 'Enregistrer les modifications');
      final call = server.writesTo('PATCH', draftId).single;
      expect(server.bodyOf(call)['lock_version'], 1);
      expect(server.bodyOf(call)['mandant_party_id'], personMandantId);
    },
  );

  testWidgets('un mandat en cours ne modifie que renouvellement et note', (
    tester,
  ) async {
    final server = MandatesApi();
    await openMandates(
      tester,
      server: server,
      route: RouteName.agencyMandateNew,
      arguments: const ResourceArgs(activeId),
      size: const Size(390, 4200),
    );
    expect(find.textContaining('Ce mandat est signé'), findsOneWidget);
    expect(find.text('Mandant'), findsNothing);
    expect(find.text('Honoraires de gestion'), findsNothing);
    await tapText(tester, 'Enregistrer les modifications');
    final body = server.bodyOf(server.writesTo('PATCH', activeId).single);
    expect(
      body.keys,
      containsAll(['lock_version', 'tacit_renewal', 'renewal_months', 'note']),
    );
    expect(body.containsKey('terms'), isFalse);
    expect(body.containsKey('units'), isFalse);
  });

  testWidgets('le formulaire tient à 320 px sans débordement', (tester) async {
    await _openForm(tester, size: const Size(320, 4200), textScale: 1.3);
    expect(tester.takeException(), isNull);
    expect(find.text('Créer le mandat'), findsOneWidget);
  });
}
