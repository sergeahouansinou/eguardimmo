import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/contracts/contracts_route_names.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/wheel.dart';
import '../suppliers/suppliers_harness.dart';

Future<(Harness, SuppliersApi)> _open(
  WidgetTester tester, {
  SuppliersApi? server,
  Object? arguments,
  Size size = const Size(390, 3200),
  double textScale = 1,
}) => openSuppliers(
  tester,
  ContractRoutes.form,
  arguments: arguments,
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> pickDay(WidgetTester tester, String label, DateTime day) async {
  await tapAt(
    tester,
    find.byWidgetPredicate(
      (widget) => widget is PlancheSelectField && widget.semanticLabel == label,
    ),
  );
  await pickOnWheel(tester, day);
}

Future<Harness> _openFromSupplier(WidgetTester tester) async {
  final (app, _) = await openSuppliers(
    tester,
    RouteName.agencySupplier,
    arguments: args(supplierId),
    size: const Size(390, 3200),
  );
  await tapAt(tester, find.byTooltip('Nouveau contrat'));
  return app;
}

Future<void> _fillRequired(WidgetTester tester) async {
  await tapAt(tester, find.text('Plomberie Marne & Fils'));
  await fill(tester, 'Titre du contrat…', 'Contrôle électrique');
  await fill(tester, '0,00', '640');
  await pickDay(tester, 'Date de début', DateTime(2027));
}

void main() {
  testWidgets('création : sections, fournisseurs, sélecteurs et compteur', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Nouveau contrat',
      'Renouveler',
      'Fournisseur',
      'Plomberie Marne & Fils',
      'Élec Services 94',
      'Humidex Assèchement',
      'Contrat',
      'Aucune (contrat général)',
      'Financier',
      'Fréquence',
      'Mensuel',
      'Période',
      'Renouvellement',
      'Renouvellement automatique',
      'Reconduit le contrat à son échéance',
      'Document',
      'Joindre un document (PDF, image…)',
      'PDF, JPEG, PNG ou WebP, 10 Mo au plus.',
      'Ajouter des détails · 2 champs facultatifs',
      '4',
      'champs requis',
      'Créer le contrat',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('Préavis (jours)'), findsNothing);
  });

  testWidgets('formulaire vide : quatre messages et aucune écriture', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Créer le contrat'));
    for (final text in [
      'Veuillez sélectionner un fournisseur.',
      'Le titre est obligatoire.',
      'Saisissez un montant supérieur à 0, avec 2 décimales au plus.',
      'Veuillez saisir une date de début valide (JJ/MM/AAAA).',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(writes(app), isEmpty);
  });

  testWidgets('création depuis la fiche fournisseur : POST complet', (
    tester,
  ) async {
    final app = await _openFromSupplier(tester);
    await fill(tester, 'Titre du contrat…', 'Contrôle électrique');
    await fill(tester, '0,00', '640');
    await pickDay(tester, 'Date de début', DateTime(2027));
    await tapAt(tester, find.text('Mensuel'));
    await tapAt(tester, find.text('Annuel'));
    await tapAt(tester, find.text('Aucune (contrat général)'));
    await tapAt(tester, find.text('Résidence Voisin'));
    await tapAt(tester, find.byType(PlancheSwitch));
    await fill(tester, '30', '30');
    await tapAt(
      tester,
      find.text('Ajouter des détails · 2 champs facultatifs'),
    );
    await fill(tester, 'Nom du contact pour ce contrat…', 'Sophie Renard');
    expect(find.text('champs requis'), findsNothing);
    await tapAt(tester, find.text('Créer le contrat'));
    final post = writes(app).single;
    expect(post.method, 'POST');
    expect(post.path, endsWith('/supplier-contracts'));
    expect(post.body, {
      'supplier_profile_id': supplierId,
      'title': 'Contrôle électrique',
      'description': null,
      'property_id': propertyId,
      'amount_minor': 64000,
      'frequency': 'annual',
      'starts_on': '2027-01-01',
      'ends_on': null,
      'auto_renew': true,
      'renewal_notice_days': 30,
      'contact_name': 'Sophie Renard',
    });
    expect(find.text('Contrat créé avec succès'), findsOneWidget);
  });

  testWidgets('date de fin avant le début : message, aucune écriture', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _fillRequired(tester);
    await pickDay(tester, 'Date de fin', DateTime(2026, 12));
    expect(
      find.text('La date de fin doit être valide et postérieure au début.'),
      findsOneWidget,
    );
    await tapAt(tester, find.text('Créer le contrat'));
    expect(writes(app), isEmpty);
  });

  testWidgets('montant à trois décimales : refusé', (tester) async {
    await _open(tester);
    await fill(tester, '0,00', '12,345');
    expect(
      find.text(
        'Saisissez un montant supérieur à 0, avec 2 décimales au plus.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('préavis invalide avec renouvellement automatique', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _fillRequired(tester);
    await tapAt(tester, find.byType(PlancheSwitch));
    await fill(tester, '30', '400');
    await tapAt(tester, find.text('Créer le contrat'));
    expect(find.text('Saisissez un nombre entier de jours.'), findsOneWidget);
    expect(writes(app), isEmpty);
  });

  testWidgets('Renouveler : reprend le contrat, envoie renews_contract_id', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Renouveler'));
    expect(find.text('Renouveler un contrat'), findsOneWidget);
    await tapAt(tester, find.text('Astreinte plomberie'));
    expect(find.text('Repris du contrat CT-2026-001.'), findsOneWidget);
    expect(find.text('01/01/2027'), findsOneWidget);
    await tapAt(tester, find.text('Créer le contrat'));
    final post = writes(app).single;
    final body = post.body! as Map<String, Object?>;
    expect(body['renews_contract_id'], activeContractId);
    expect(body['supplier_profile_id'], supplierId);
    expect(body['title'], 'Astreinte plomberie');
    expect(body['amount_minor'], 22000);
    expect(body['frequency'], 'monthly');
    expect(body['starts_on'], '2027-01-01');
  });

  testWidgets('Renouveler puis Annuler : champs remis à zéro', (tester) async {
    await _open(tester);
    await tapAt(tester, find.text('Renouveler'));
    await tapAt(tester, find.text('Astreinte plomberie'));
    await tapAt(tester, find.text('Annuler'));
    expect(find.text('Repris du contrat CT-2026-001.'), findsNothing);
    expect(find.text('01/01/2027'), findsNothing);
  });

  testWidgets('modification : fournisseur figé et PATCH avec lock_version', (
    tester,
  ) async {
    final (app, _) = await openSuppliers(
      tester,
      ContractRoutes.detail,
      arguments: args(draftContractId),
      size: const Size(390, 3200),
    );
    await tester.tap(find.byTooltip('Modifier le contrat'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier le contrat'), findsOneWidget);
    expect(find.text('Humidex Assèchement'), findsNothing);
    expect(find.text('Renouveler'), findsNothing);
    expect(find.text('640,00'), findsOneWidget);
    expect(
      find.text('Contrôle électrique des parties communes'),
      findsOneWidget,
    );
    app.api.calls.clear();
    await tapAt(tester, find.text('Enregistrer'));
    final patch = writes(app).single;
    expect(patch.method, 'PATCH');
    expect(patch.path, endsWith('/supplier-contracts/$draftContractId'));
    final body = patch.body! as Map<String, Object?>;
    expect(body['lock_version'], 2);
    expect(body['amount_minor'], 64000);
    expect(body['title'], 'Contrôle électrique des parties communes');
    expect(find.text('Contrat modifié'), findsOneWidget);
  });

  testWidgets('refus du serveur : message du serveur, formulaire conservé', (
    tester,
  ) async {
    final server = SuppliersApi()
      ..script['POST /supplier-contracts'] = [
        problem(
          409,
          'supplier_unavailable',
          'Ce fournisseur ne peut plus recevoir de contrat.',
        ),
      ];
    await _open(tester, server: server);
    await _fillRequired(tester);
    await tapAt(tester, find.text('Créer le contrat'));
    expect(
      find.text('Ce fournisseur ne peut plus recevoir de contrat.'),
      findsOneWidget,
    );
    expect(find.text('Créer le contrat'), findsOneWidget);
  });

  testWidgets('biens illisibles : message puis Réessayer', (tester) async {
    final server = SuppliersApi()
      ..script['GET /properties'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    await tapAt(tester, find.text('Aucune (contrat général)'));
    expect(find.text('Résidence Voisin'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(375, 3200), 1.0),
    (const Size(320, 3200), 1.0),
    (const Size(320, 3200), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} x$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      await tapAt(tester, find.byType(PlancheSwitch));
      await tapAt(
        tester,
        find.text('Ajouter des détails · 2 champs facultatifs'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
