import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:eguardimmo/features/agency/leads/models/lead_enums.dart';
import 'package:flutter/material.dart' show TextField;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leads_api.dart';
import 'support/leads_harness.dart';

Finder segment(String label) => find.descendant(
  of: find.byType(KitSegments<LeadStatus>),
  matching: find.text(label),
);

Future<void> openReply(WidgetTester tester) async {
  await tester.tap(find.text('Répondre au prospect'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('« Créer le locataire » préremplit les coordonnées', (
    tester,
  ) async {
    final (app, _) = await openLead(
      tester,
      server: LeadsApi()..detail = leadsFixture('detail_manual'),
      id: manualLeadId,
    );
    await tester.tap(find.text('Créer le locataire'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyTenantNew);
    for (final value in [
      'Jean',
      'Dupont',
      'jean.dupont@example.com',
      '+33 6 12 34 56 78',
    ]) {
      expect(find.widgetWithText(TextField, value), findsOneWidget);
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('la fiche d’un lead de l’application montre ses blocs', (
    tester,
  ) async {
    await openLead(tester);
    expect(find.text('Détail du lead'), findsOneWidget);
    expect(find.text('Marie K.'), findsOneWidget);
    expect(find.text('Nouveau'), findsNWidgets(2));
    expect(find.text('Annonce en ligne'), findsOneWidget);
    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('E-mail'), findsNothing);
    expect(find.text('Téléphone'), findsNothing);
    expect(find.text('Reçu le'), findsOneWidget);
    expect(find.text('Source'), findsOneWidget);
    expect(find.text('Application'), findsOneWidget);
    expect(find.text('Visite souhaitée'), findsOneWidget);
    expect(find.text('Samedi matin'), findsOneWidget);
    expect(find.text('Message'), findsOneWidget);
    expect(find.textContaining('avec mon conjoint'), findsOneWidget);
    expect(find.text('Annonce'), findsOneWidget);
    expect(find.text('Studio lumineux'), findsOneWidget);
    expect(find.textContaining('Cotonou'), findsOneWidget);
    expect(find.text('Réf. abcdefghjkmn'), findsOneWidget);
    expect(find.text('Statut'), findsOneWidget);
    expect(find.text('Répondre au prospect'), findsOneWidget);
    expect(find.text('Créer le locataire'), findsOneWidget);
  });

  testWidgets('un lead saisi par l’agence montre e-mail et téléphone', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await openLead(
      tester,
      server: LeadsApi()..detail = leadsFixture('detail_manual'),
      id: manualLeadId,
    );
    expect(find.text('jean.dupont@example.com'), findsOneWidget);
    expect(find.text('+33 6 12 34 56 78'), findsOneWidget);
    expect(find.text('Téléphone'), findsNWidgets(2));
    expect(find.text('Aucun message.'), findsOneWidget);
    expect(find.byTooltip('Copier l’e-mail'), findsOneWidget);
    expect(find.byTooltip('Copier le téléphone'), findsOneWidget);
    expect(find.byTooltip('Appeler'), findsOneWidget);
    await tester.tap(find.byTooltip('Copier l’e-mail'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(copied, 'jean.dupont@example.com');
    expect(find.text('Copié'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets(
    'une annonce en brouillon sans titre est nommée par sa référence',
    (tester) async {
      await openLead(
        tester,
        server: LeadsApi()..detail = leadsFixture('detail_walk_in'),
        id: walkInLeadId,
      );
      expect(find.text('Annonce en brouillon'), findsOneWidget);
      expect(find.text('Annonce abcdefghjkmq'), findsOneWidget);
      expect(find.text('Visite directe'), findsOneWidget);
    },
  );

  testWidgets('passer à Répondu appelle le serveur et confirme', (
    tester,
  ) async {
    final (_, api) = await openLead(tester);
    await tester.tap(segment('Répondu'));
    await tester.pumpAndSettle();
    expect(api.writesTo('/listings/leads/$appLeadId/answer'), hasLength(1));
    expect(find.text('Statut mis à jour'), findsOneWidget);
    expect(find.text('Répondu'), findsNWidgets(2));
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('repasser à Nouveau rouvre le lead', (tester) async {
    final (_, api) = await openLead(
      tester,
      server: LeadsApi()
        ..detail = leadsFixture('detail_manual')
        ..leadId = manualLeadId,
      id: manualLeadId,
    );
    await tester.tap(segment('Nouveau'));
    await tester.pumpAndSettle();
    expect(api.writesTo('/listings/leads/$manualLeadId/reopen'), hasLength(1));
    expect(find.text('Statut mis à jour'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('toucher le statut déjà actif n’envoie rien', (tester) async {
    final (_, api) = await openLead(tester);
    await tester.tap(segment('Nouveau'));
    await tester.pumpAndSettle();
    expect(api.writes, isEmpty);
  });

  testWidgets('un refus du serveur est affiché et le statut reste', (
    tester,
  ) async {
    final server = LeadsApi();
    server.script['POST /listings/leads/$appLeadId/answer'] = [
      leadsProblem('problem_not_found', 404),
    ];
    await openLead(tester, server: server);
    await tester.tap(segment('Répondu'));
    await tester.pumpAndSettle();
    expect(find.text('Cette demande de visite n\'existe pas.'), findsOneWidget);
    expect(find.text('Statut mis à jour'), findsNothing);
    expect(find.text('Nouveau'), findsNWidgets(2));
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('un lead introuvable affiche le message et réessaie', (
    tester,
  ) async {
    final server = LeadsApi();
    server.script['GET /listings/leads/$appLeadId'] = [
      leadsProblem('problem_not_found', 404),
    ];
    await openLead(tester, server: server);
    expect(find.text('Cette demande de visite n\'existe pas.'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('Marie K.'), findsOneWidget);
  });

  testWidgets('répondre propose seulement les moyens disponibles', (
    tester,
  ) async {
    await openLead(tester);
    await openReply(tester);
    expect(find.text('Écrire un e-mail'), findsNothing);
    expect(find.text('Appeler'), findsNothing);
    expect(find.text('Planifier une visite'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Planifier une visite'), findsNothing);
  });

  testWidgets('répondre par e-mail ouvre la messagerie', (tester) async {
    final (app, _) = await openLead(
      tester,
      server: LeadsApi()
        ..detail = leadsFixture('detail_manual')
        ..leadId = manualLeadId,
      id: manualLeadId,
    );
    await openReply(tester);
    expect(find.text('Appeler'), findsWidgets);
    expect(find.text('Voir la visite planifiée'), findsOneWidget);
    expect(find.text('Planifier une visite'), findsNothing);
    await tester.tap(find.text('Écrire un e-mail'));
    await tester.pumpAndSettle();
    expect(app.opener.opened.single.scheme, 'mailto');
    expect(app.opener.opened.single.path, 'jean.dupont@example.com');
  });

  testWidgets('planifier une visite ouvre le formulaire de visite', (
    tester,
  ) async {
    final (app, _) = await openLead(tester);
    await openReply(tester);
    await tester.tap(find.text('Planifier une visite'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyVisitForm);
  });

  testWidgets('créer le locataire ouvre la saisie d’un locataire', (
    tester,
  ) async {
    final (app, _) = await openLead(tester);
    await tester.tap(find.text('Créer le locataire'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyTenantNew);
  });

  testWidgets('la carte annonce ouvre la fiche de l’annonce', (tester) async {
    final (app, _) = await openLead(tester);
    await tester.tap(find.text('Réf. abcdefghjkmn'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyListingItem);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await openLead(
      tester,
      server: LeadsApi()..detail = leadsFixture('detail_manual'),
      id: manualLeadId,
      size: const Size(320, 2400),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Jean Dupont'), findsOneWidget);
  });
}
