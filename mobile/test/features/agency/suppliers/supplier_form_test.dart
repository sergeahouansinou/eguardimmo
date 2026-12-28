import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_profile.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'suppliers_harness.dart';

Future<(Harness, SuppliersApi)> _open(
  WidgetTester tester, {
  SuppliersApi? server,
  Object? arguments,
  Size size = const Size(390, 2600),
  double textScale = 1,
}) => openSuppliers(
  tester,
  RouteName.agencySupplierForm,
  arguments: arguments,
  server: server,
  size: size,
  textScale: textScale,
);

ItemArgs<SupplierProfile> _existing() => ItemArgs(
  SupplierProfile.fromJson(
    apiObject('agency/suppliers/supplier')['data']! as Map<String, Object?>,
  ),
);

void main() {
  testWidgets('création : annuaire, métiers, conditions et compteur', (
    tester,
  ) async {
    await _open(tester);
    expect(
      find.textContaining('Société ou personne', findRichText: true),
      findsOneWidget,
    );
    for (final text in [
      'Nouveau fournisseur',
      'Dernier fournisseur',
      'Contact de l’annuaire',
      '[TEST] Plomberie D',
      '[TEST] Plomberie Mobile',
      'Métiers',
      'Choisir les métiers',
      'Conditions',
      'Fournisseur préféré',
      'Proposé en premier pour les interventions',
      'Ajouter des détails · 2 champs facultatifs',
      'champ requis',
      'Créer le fournisseur',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    await tapAt(tester, find.text('Choisir les métiers'));
    expect(find.text('Plomberie'), findsOneWidget);
    expect(find.text('Électricité'), findsOneWidget);
  });

  testWidgets('sans contact : message et aucune écriture', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Créer le fournisseur'));
    expect(find.text('Sélectionnez un contact de l’annuaire.'), findsOneWidget);
    expect(writes(app), isEmpty);
  });

  testWidgets('création complète : POST avec le corps attendu', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('[TEST] Plomberie Mobile'));
    expect(
      find.text(
        'Identité et coordonnées proviennent de l’annuaire ; modifiez-les depuis la fiche du contact.',
      ),
      findsOneWidget,
    );
    await tapAt(tester, find.text('Choisir les métiers'));
    await tapAt(tester, find.text('Plomberie'));
    await tapAt(tester, find.text('Terminer'));
    await tapAt(tester, find.byType(PlancheSwitch));
    await tapAt(
      tester,
      find.text('Ajouter des détails · 2 champs facultatifs'),
    );
    await fill(tester, 'Ex. 30', '30');
    await fill(
      tester,
      'Note visible de l’équipe uniquement (facultatif)…',
      'Appeler avant.',
    );
    await tester.pumpAndSettle();
    expect(find.text('14 / 500'), findsOneWidget);
    await tapAt(tester, find.text('Créer le fournisseur'));
    final post = writes(app).single;
    expect(post.method, 'POST');
    expect(post.path, endsWith('/suppliers'));
    expect(post.body, {
      'party_id': '01a29878-a70c-735b-b542-1f430b16bad5',
      'trade_term_ids': [plumbingId],
      'preferred': true,
      'payment_terms_days': 30,
      'internal_note': 'Appeler avant.',
    });
    expect(find.text('Fournisseur créé avec succès'), findsOneWidget);
  });

  testWidgets('délai de paiement hors bornes : message, aucune écriture', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('[TEST] Plomberie Mobile'));
    await tapAt(
      tester,
      find.text('Ajouter des détails · 2 champs facultatifs'),
    );
    await fill(tester, 'Ex. 30', '400');
    await tester.pumpAndSettle();
    expect(
      find.text('Saisissez un nombre entier entre 0 et 365.'),
      findsOneWidget,
    );
    await tapAt(tester, find.text('Créer le fournisseur'));
    expect(writes(app), isEmpty);
  });

  testWidgets('« Dernier fournisseur » reprend métiers et délai, annulable', (
    tester,
  ) async {
    await _open(tester);
    await tapAt(tester, find.text('Dernier fournisseur'));
    expect(find.text('Repris du dernier fournisseur.'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    await tapAt(tester, find.text('Annuler'));
    expect(find.text('Repris du dernier fournisseur.'), findsNothing);
  });

  testWidgets('recherche : aucun résultat', (tester) async {
    final server = SuppliersApi()
      ..script['GET /parties'] = [emptyList('suppliers/parties_search')];
    await _open(tester, server: server);
    expect(
      find.text('Aucun contact ne correspond à cette recherche.'),
      findsOneWidget,
    );
  });

  testWidgets('refus du serveur : message en rouge, formulaire conservé', (
    tester,
  ) async {
    final server = SuppliersApi()
      ..script['POST /suppliers'] = [
        problem(409, 'supplier_exists', 'Ce prestataire existe déjà.'),
      ];
    await _open(tester, server: server);
    await tapAt(tester, find.text('[TEST] Plomberie Mobile'));
    await tapAt(tester, find.text('Créer le fournisseur'));
    expect(find.text('Ce prestataire existe déjà.'), findsOneWidget);
    expect(find.text('Créer le fournisseur'), findsOneWidget);
  });

  testWidgets('modification : contact figé et PATCH du corps complet', (
    tester,
  ) async {
    final (app, _) = await _open(tester, arguments: _existing());
    expect(find.text('Modifier le fournisseur'), findsOneWidget);
    expect(find.text('Plomberie Marne & Fils'), findsOneWidget);
    expect(
      find.textContaining('Société ou personne', findRichText: true),
      findsNothing,
    );
    expect(find.text('Dernier fournisseur'), findsNothing);
    await tapAt(tester, find.text('Enregistrer'));
    final patch = writes(app).single;
    expect(patch.method, 'PATCH');
    expect(patch.path, endsWith('/suppliers/$supplierId'));
    expect(patch.body, {
      'trade_term_ids': [plumbingId],
      'preferred': true,
      'payment_terms_days': 30,
      'internal_note': 'Intervient sous 24 h pour les fuites.',
    });
    expect(find.text('Fournisseur modifié'), findsOneWidget);
  });

  testWidgets('métiers illisibles : message puis Réessayer', (tester) async {
    final server = SuppliersApi()
      ..script['GET /catalog/vocabularies/intervention_nature/terms'] = [
        apiFixture('agency/suppliers/trade_terms'),
        apiFixture('agency/suppliers/trade_terms'),
        networkFailure(),
      ];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Métiers'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(375, 2600), 1.0),
    (const Size(320, 2600), 1.0),
    (const Size(320, 2600), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} x$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      await tapAt(tester, find.text('[TEST] Plomberie Mobile'));
      await tapAt(
        tester,
        find.text('Ajouter des détails · 2 champs facultatifs'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
