import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'suppliers_api.dart';
import 'suppliers_harness.dart';

Finder _field(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

Future<void> _type(WidgetTester tester, String hint, String text) async {
  await tester.ensureVisible(_field(hint));
  await tester.enterText(_field(hint), text);
  await tester.pump();
}

List<RecordedCall> _writes(Harness app) =>
    app.api.calls.where((call) => call.method != 'GET').toList();

SupplierProfile _profile() => SupplierProfile.fromJson(
  supplierWith('supplier')['data']! as Map<String, Object?>,
);

void main() {
  testWidgets('création : contact et profil valides, puis fiche ouverte', (
    tester,
  ) async {
    final (app, _) = await openSuppliers(tester, RouteName.agencySupplierForm);
    await tapText(tester, 'Nouveau contact');
    await _type(tester, 'Ex. : Plomberie Martin', '[TEST] Plomberie Mobile');
    await _type(tester, 'contact@exemple.fr', 'contact@plomberie-mobile.test');
    await _type(tester, 'Ex. : +33 6 12 34 56 78', '+22997000011');
    await _type(tester, 'Numéro et rue', '12 rue des Artisans');
    await _type(tester, 'Ex. : 69000', '01000');
    await _type(tester, 'Ex. : Lyon', 'Cotonou');
    await tester.enterText(_field('Ex. : FR'), 'bj');
    await tapText(tester, 'Plomberie');
    await _type(tester, 'Ex. : 30', '30');
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tapText(tester, 'Créer le prestataire');

    final writes = _writes(app);
    expect(writes.map((call) => call.path), [
      '$orgPrefix/parties',
      '$orgPrefix/suppliers',
    ]);
    expect(writes.first.body, {
      'kind': 'company',
      'company_name': '[TEST] Plomberie Mobile',
      'contact_points': [
        {
          'type': 'email',
          'value': 'contact@plomberie-mobile.test',
          'primary': true,
        },
        {'type': 'phone', 'value': '+22997000011', 'primary': true},
      ],
      'address': {
        'line1': '12 rue des Artisans',
        'postal_code': '01000',
        'city': 'Cotonou',
        'country': 'BJ',
      },
    });
    expect(writes.last.body, {
      'party_id': partyId,
      'trade_term_ids': [plumbingId],
      'preferred': true,
      'payment_terms_days': 30,
      'internal_note': null,
    });
    expect(
      app.router.current,
      const AppLocation(RouteName.agencySupplier, ResourceArgs(profileId)),
    );
  });

  testWidgets('création : pays prérempli depuis l\'organisation', (
    tester,
  ) async {
    await openSuppliers(tester, RouteName.agencySupplierForm);
    await tapText(tester, 'Nouveau contact');
    final country = tester.widget<TextField>(_field('Ex. : FR'));
    expect(country.controller?.text, 'FR');
  });

  testWidgets('création : champs invalides signalés, aucune écriture', (
    tester,
  ) async {
    final (app, _) = await openSuppliers(tester, RouteName.agencySupplierForm);
    await tapText(tester, 'Créer le prestataire');
    expect(find.text('Sélectionnez un contact de l’annuaire.'), findsOneWidget);
    expect(_writes(app), isEmpty);

    await tapText(tester, 'Nouveau contact');
    await _type(tester, 'contact@exemple.fr', 'pas-un-courriel');
    await _type(tester, 'Ex. : 30', '400');
    await _type(tester, 'Numéro et rue', '12 rue des Artisans');
    await tapText(tester, 'Créer le prestataire');
    expect(find.text('Le nom de la société est obligatoire.'), findsOneWidget);
    expect(
      find.text('Saisissez un nombre entier entre 0 et 365.'),
      findsOneWidget,
    );
    expect(find.text('Saisissez la ville.'), findsOneWidget);
    expect(_writes(app), isEmpty);
  });

  testWidgets('recherche : deux caractères minimum, choix puis création', (
    tester,
  ) async {
    final (app, _) = await openSuppliers(tester, RouteName.agencySupplierForm);
    await _type(tester, 'Nom, société (2 caractères minimum)', 'p');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Saisissez au moins 2 caractères'),
      findsOneWidget,
    );
    expect(
      app.api.calls.where((call) => call.path == '$orgPrefix/parties'),
      isEmpty,
    );

    await _type(tester, 'Nom, société (2 caractères minimum)', 'plom');
    await tester.pumpAndSettle();
    final search = app.api.calls.singleWhere(
      (call) => call.path == '$orgPrefix/parties',
    );
    expect(search.query?['q'], 'plom');
    expect(find.text('[TEST] Plomberie D'), findsOneWidget);
    await tapText(tester, '[TEST] Plomberie Mobile');
    expect(find.textContaining('Contact choisi'), findsOneWidget);
    await tapText(tester, 'Créer le prestataire');

    expect(_writes(app).map((call) => call.path), ['$orgPrefix/suppliers']);
    expect((_writes(app).single.body! as Map)['party_id'], partyId);
  });

  testWidgets('refus du serveur : erreur sous le champ, contact conservé', (
    tester,
  ) async {
    final server = SuppliersApi()
      ..failures['POST /suppliers'] = [
        supplierProblem('problem_supplier_invalid', status: 422),
      ];
    final (app, _) = await openSuppliers(
      tester,
      RouteName.agencySupplierForm,
      server: server,
    );
    await tapText(tester, 'Nouveau contact');
    await _type(tester, 'Ex. : Plomberie Martin', '[TEST] Plomberie Mobile');
    await tapText(tester, 'Créer le prestataire');
    expect(
      find.text(
        'Le champ payment terms days ne doit pas être supérieur à 365.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('est créé'), findsOneWidget);

    await tapText(tester, 'Créer le prestataire');
    expect(
      _writes(app).where((call) => call.path == '$orgPrefix/parties'),
      hasLength(1),
    );
    expect(
      app.router.current,
      const AppLocation(RouteName.agencySupplier, ResourceArgs(profileId)),
    );
  });

  testWidgets('contact refusé par le serveur : erreur sous le champ', (
    tester,
  ) async {
    final server = SuppliersApi()
      ..failures['POST /parties'] = [
        supplierProblem('problem_party_invalid', status: 422),
      ];
    final (app, _) = await openSuppliers(
      tester,
      RouteName.agencySupplierForm,
      server: server,
    );
    await tapText(tester, 'Nouveau contact');
    await _type(tester, 'Ex. : Plomberie Martin', 'X');
    await tapText(tester, 'Créer le prestataire');
    expect(
      find.text('Ce champ est obligatoire pour ce type de contact.'),
      findsOneWidget,
    );
    expect(_writes(app), hasLength(1));
  });

  testWidgets('doublon possible : confirmation, puis allow_duplicate', (
    tester,
  ) async {
    final server = SuppliersApi()
      ..failures['POST /parties'] = [
        supplierProblem('problem_party_duplicate', status: 409),
      ];
    final (app, _) = await openSuppliers(
      tester,
      RouteName.agencySupplierForm,
      server: server,
    );
    await tapText(tester, 'Nouveau contact');
    await _type(tester, 'Ex. : Plomberie Martin', '[TEST] Plomberie Mobile');
    await tapText(tester, 'Créer le prestataire');
    expect(find.textContaining('ressemble à celui-ci'), findsOneWidget);
    expect(find.text('Créer quand même'), findsOneWidget);
    expect(_writes(app), hasLength(1));

    await tapText(tester, 'Créer quand même');
    final writes = _writes(app);
    expect((writes[1].body! as Map)['allow_duplicate'], isTrue);
    expect(writes.last.path, '$orgPrefix/suppliers');
  });

  testWidgets('modification : champs préremplis, PATCH complet', (
    tester,
  ) async {
    final (app, _) = await openSuppliers(
      tester,
      RouteName.agencySupplierForm,
      arguments: ItemArgs<SupplierProfile>(_profile()),
    );
    expect(find.text('Modifier le prestataire'), findsOneWidget);
    expect(find.text('Rechercher un contact'), findsNothing);
    final payment = tester.widget<TextField>(_field('Ex. : 30'));
    expect(payment.controller?.text, '30');
    await _type(tester, 'Ex. : 30', '45');
    await tapText(tester, 'Enregistrer les modifications');

    final patch = _writes(app).single;
    expect(patch.method, 'PATCH');
    expect(patch.path, '$orgPrefix/suppliers/$profileId');
    expect(patch.body, {
      'trade_term_ids': [plumbingId],
      'preferred': true,
      'payment_terms_days': 45,
      'internal_note': 'Intervient sous 24 h.',
    });
  });

  testWidgets('sans argument valide : écran d\'erreur de route', (
    tester,
  ) async {
    await openSuppliers(
      tester,
      RouteName.agencySupplierForm,
      arguments: 'n\'importe quoi',
    );
    expect(find.text('Créer le prestataire'), findsNothing);
  });

  testWidgets('sans argument : 320 px, texte agrandi, sans débordement', (
    tester,
  ) async {
    await openSuppliers(
      tester,
      RouteName.agencySupplierForm,
      size: const Size(320, 1800),
      textScale: 1.6,
    );
    await tapText(tester, 'Nouveau contact');
    expect(tester.takeException(), isNull);
  });
}
