import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/kit/kit_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/leads_api.dart';
import 'support/leads_harness.dart';

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is KitTextField && widget.semanticLabel == label,
  ),
  matching: find.byType(TextField),
);

Future<void> type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.enterText(field(label), text);
  await tester.pumpAndSettle();
}

Future<void> chooseListing(WidgetTester tester, String title) async {
  await tester.tap(find.text('Sélectionner une propriété').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

Future<void> fillRequired(WidgetTester tester) async {
  await chooseListing(tester, 'Studio lumineux');
  await type(tester, 'Nom complet', 'Marie Dupont');
  await type(tester, 'E-mail', 'marie.dupont@example.com');
  await tester.ensureVisible(find.text('Flexible'));
  await tester.tap(find.text('Flexible'));
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester) async {
  await tester.tap(find.text('Créer le lead'));
  await tester.pumpAndSettle();
}

void mockClipboard(WidgetTester tester, String? text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => call.method == 'Clipboard.getData' && text != null
        ? {'text': text}
        : null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

Future<(dynamic, LeadsApi)> openForm(
  WidgetTester tester, {
  LeadsApi? server,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) => openLeads(
  tester,
  server: server,
  route: RouteName.agencyLeadNew,
  size: size,
  textScale: textScale,
);

Finder get sourceField => find.byWidgetPredicate(
  (w) => w is KitPickField && w.semanticLabel == 'Source',
);

Future<void> openSources(WidgetTester tester) async {
  await tester.ensureVisible(sourceField);
  await tester.tap(sourceField);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le formulaire reprend les blocs de la planche', (tester) async {
    await openForm(tester);
    expect(find.text('Nouveau lead'), findsOneWidget);
    for (final text in [
      'Appel reçu',
      'Coller',
      'Contacts',
      'Propriété',
      'Informations du prospect',
      'Détails',
      'Nom complet',
      'E-mail',
      'Source',
      'Créneau de visite souhaité',
      'Sélectionner une propriété',
      'Annonce rattachée à la demande',
      'Cette semaine',
      'Semaine prochaine',
      'Flexible',
      'Ajouter des détails · 2 champs facultatifs',
      'Créer le lead',
      'champs requis',
    ]) {
      expect(
        find.textContaining(text, findRichText: true),
        findsAtLeastNWidgets(1),
        reason: text,
      );
    }
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Téléphone'), findsOneWidget);
    await openSources(tester);
    expect(find.text('Téléphone'), findsNWidgets(2));
    for (final choice in [
      'Site web',
      'Visite directe',
      'Recommandation',
      'Autre',
    ]) {
      expect(find.text(choice), findsOneWidget, reason: choice);
    }
    expect(find.text('Application'), findsNothing);
    await tester.tap(find.text('Téléphone').last);
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsNothing);
  });

  testWidgets('ajouter des détails révèle téléphone et message', (
    tester,
  ) async {
    await openForm(tester);
    await tester.tap(find.text('Ajouter des détails · 2 champs facultatifs'));
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsOneWidget);
    expect(find.text('0 / 1000'), findsOneWidget);
    expect(
      find.text('Ajouter des détails · 2 champs facultatifs'),
      findsNothing,
    );
    await type(tester, 'Message', 'Bonjour');
    expect(find.text('7 / 1000'), findsOneWidget);
    expect(field('Téléphone'), findsOneWidget);
  });

  testWidgets('valider à vide signale chaque champ sans rien envoyer', (
    tester,
  ) async {
    final (_, api) = await openForm(tester);
    await submit(tester);
    expect(find.text('Propriété requise.'), findsOneWidget);
    expect(find.text('Ce champ est requis.'), findsNWidgets(2));
    expect(find.text('Indiquez un créneau ou « Flexible ».'), findsOneWidget);
    expect(find.text('Corrigez les champs signalés en rouge.'), findsOneWidget);
    expect(api.writes, isEmpty);
  });

  testWidgets('un e-mail invalide est refusé', (tester) async {
    final (_, api) = await openForm(tester);
    await fillRequired(tester);
    await type(tester, 'E-mail', 'pas-un-email');
    await submit(tester);
    expect(find.text('Email invalide.'), findsOneWidget);
    expect(api.writes, isEmpty);
  });

  testWidgets(
    'la feuille liste les annonces non archivées et mémorise le choix',
    (tester) async {
      await openForm(tester);
      await tester.tap(find.text('Sélectionner une propriété').first);
      await tester.pumpAndSettle();
      expect(find.text('Sélectionner une propriété'), findsNWidgets(2));
      expect(find.text('Studio lumineux'), findsOneWidget);
      expect(find.text('Cotonou'), findsOneWidget);
      expect(find.text('Annonce sans titre'), findsOneWidget);
      expect(find.text('Maison des Pins'), findsNothing);
      await tester.tap(find.text('Studio lumineux'));
      await tester.pumpAndSettle();
      expect(find.text('Studio lumineux'), findsOneWidget);
      expect(find.text('Annonce rattachée à la demande'), findsNothing);
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.text('Studio lumineux'));
      await tester.pumpAndSettle();
      expect(find.text('Annuler'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Studio lumineux'), findsOneWidget);
    },
  );

  testWidgets('la feuille annonce une panne et permet de réessayer', (
    tester,
  ) async {
    final server = LeadsApi();
    server.script['GET /listings/overview'] = [networkFailure()];
    await openForm(tester, server: server);
    await tester.tap(find.text('Sélectionner une propriété').first);
    await tester.pumpAndSettle();
    expect(
      find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Studio lumineux'), findsOneWidget);
  });

  testWidgets(
    'création : le corps envoyé suit le contrat, puis le lien vers les leads',
    (tester) async {
      final (_, api) = await openForm(tester);
      await fillRequired(tester);
      await submit(tester);
      final call = api.writesTo('/listings/leads').single;
      expect(api.bodyOf(call), {
        'listing_id': publishedListingId,
        'name': 'Marie Dupont',
        'email': 'marie.dupont@example.com',
        'source': 'phone',
        'requested_slot': 'Flexible',
      });
      expect(find.text('Lead créé avec succès'), findsOneWidget);
      expect(find.text('Voir les leads'), findsOneWidget);
      expect(find.text('Créer le lead'), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    },
  );

  testWidgets('création avec source, téléphone, créneau libre et message', (
    tester,
  ) async {
    final (_, api) = await openForm(tester);
    await chooseListing(tester, 'Studio lumineux');
    await type(tester, 'Nom complet', '  Jean Petit ');
    await type(tester, 'E-mail', 'jean@example.com');
    await tester.tap(find.text('Ajouter des détails · 2 champs facultatifs'));
    await tester.pumpAndSettle();
    await type(tester, 'Téléphone', '06 12 34 56 78');
    await type(tester, 'Message', 'Appel reçu ce matin.');
    await openSources(tester);
    await tester.tap(find.text('Visite directe'));
    await tester.pumpAndSettle();
    await type(tester, 'Créneau de visite souhaité', 'Jeudi 14 h');
    await submit(tester);
    expect(api.bodyOf(api.writesTo('/listings/leads').single), {
      'listing_id': publishedListingId,
      'name': 'Jean Petit',
      'email': 'jean@example.com',
      'phone': '06 12 34 56 78',
      'source': 'walk_in',
      'requested_slot': 'Jeudi 14 h',
      'message': 'Appel reçu ce matin.',
    });
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('voir les leads revient à la liste', (tester) async {
    final (app, _) = await openLeads(tester);
    await tester.tap(find.byTooltip('Nouveau lead'));
    await tester.pumpAndSettle();
    await fillRequired(tester);
    await submit(tester);
    await tester.tap(find.text('Voir les leads'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyLeadsHome);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets(
    'les erreurs de validation du serveur sont posées sur les champs',
    (tester) async {
      final server = LeadsApi();
      server.script['POST /listings/leads'] = [
        leadsProblem('problem_validation', 422),
      ];
      final (_, api) = await openForm(tester, server: server);
      await fillRequired(tester);
      await submit(tester);
      expect(
        find.text('Le champ e-mail doit être une adresse e-mail valide.'),
        findsWidgets,
      );
      expect(find.text('Le champ créneau est trop long.'), findsOneWidget);
      expect(find.text('Créer le lead'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 4));
      await type(tester, 'E-mail', 'marie@example.com');
      expect(
        find.text('Le champ e-mail doit être une adresse e-mail valide.'),
        findsNothing,
      );
      await submit(tester);
      expect(api.writesTo('/listings/leads'), hasLength(2));
      await tester.pumpAndSettle(const Duration(seconds: 4));
    },
  );

  testWidgets('un refus sans champ est affiché avec son message', (
    tester,
  ) async {
    final server = LeadsApi();
    server.script['POST /listings/leads'] = [
      leadsProblem('problem_role_forbidden', 403),
    ];
    await openForm(tester, server: server);
    await fillRequired(tester);
    await submit(tester);
    expect(find.text('Votre rôle ne permet pas cette action.'), findsWidgets);
    expect(find.text('Créer le lead'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('Appel reçu règle la source, ouvre le téléphone et s’annule', (
    tester,
  ) async {
    await openForm(tester);
    await openSources(tester);
    await tester.tap(find.text('Site web'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appel reçu'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Source « Téléphone » choisie : saisissez le nom et le numéro de l’appelant.',
      ),
      findsOneWidget,
    );
    expect(field('Téléphone'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(field('Téléphone'), findsNothing);
    expect(find.textContaining('Source « Téléphone »'), findsNothing);
  });

  testWidgets('Coller reprend nom, e-mail et téléphone du presse-papiers', (
    tester,
  ) async {
    mockClipboard(
      tester,
      'Jean Dupont\njean.dupont@example.com\n06 12 34 56 78',
    );
    await openForm(tester);
    await tester.tap(find.text('Coller'));
    await tester.pumpAndSettle();
    expect(
      find.text('3 informations trouvées dans le texte collé.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(field('Nom complet')).controller!.text,
      'Jean Dupont',
    );
    expect(
      tester.widget<TextField>(field('E-mail')).controller!.text,
      'jean.dupont@example.com',
    );
    expect(
      tester.widget<TextField>(field('Téléphone')).controller!.text,
      '06 12 34 56 78',
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field('Nom complet')).controller!.text, '');
  });

  testWidgets('Coller sans texte exploitable prévient', (tester) async {
    mockClipboard(tester, null);
    await openForm(tester);
    await tester.tap(find.text('Coller'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Le presse-papiers est vide : copiez d’abord le texte à coller.',
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 4));
    mockClipboard(tester, 'rien à reconnaître ici');
    await tester.tap(find.text('Coller'));
    await tester.pumpAndSettle();
    expect(
      find.text('Aucune information reconnue dans le texte collé.'),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('Contacts annonce que le carnet n’est pas accessible', (
    tester,
  ) async {
    await openForm(tester);
    await tester.tap(find.text('Contacts'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Le carnet d’adresses n’est pas accessible depuis cette application.',
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await openForm(tester, size: const Size(320, 2600), textScale: 2);
    await tester.tap(find.text('Ajouter des détails · 2 champs facultatifs'));
    await tester.pumpAndSettle();
    await submit(tester);
    expect(tester.takeException(), isNull);
  });
}
