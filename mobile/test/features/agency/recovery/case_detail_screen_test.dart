import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart' show Harness;
import 'recovery_harness.dart';

Future<(Harness, RecoveryApi)> _case(
  WidgetTester tester, {
  String id = recoveryCaseId,
  RecoveryApi? server,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) => openRecovery(
  tester,
  path: RouteName.agencyRecoveryCase,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

RecoveryApi _withBundle() =>
    RecoveryApi()..caseDetail = apiFixture('agency/people/case_with_bundle');

Map<String, Object?> _closed() {
  final body = apiObject('agency/people/case_open');
  final data = body['data']! as Map<String, Object?>;
  data['status'] = 'closed';
  data['closed_on'] = '2026-12-22';
  data['status_reason'] = 'Payé intégralement';
  return body;
}

Finder _field(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

String _actsPath() => '/org/$agencyOrgId/recovery/cases/$recoveryCaseId/acts';

void main() {
  group('dossier (planche 160)', () {
    testWidgets('en-tête, chiffres, créances et historique', (tester) async {
      await _case(tester);
      expect(find.text('RC-2026-0001'), findsNWidgets(2));
      expect(find.text('Amiable'), findsOneWidget);
      expect(find.text('Locataire'), findsOneWidget);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Bail'), findsOneWidget);
      expect(find.text('BL-2026-71891'), findsOneWidget);
      expect(find.text('Ouvert le'), findsOneWidget);
      expect(find.text('21 déc. 2026'), findsWidgets);
      expect(find.text('Fermé le'), findsNothing);
      expect(find.text('Total dû'), findsOneWidget);
      expect(find.text('Créances'), findsNWidgets(2));
      expect(find.text('Actions'), findsOneWidget);
      expect(find.text('Loyer de décembre 2026'), findsOneWidget);
      expect(
        find.text('Échue le 05 déc. 2026 · 17 jours de retard'),
        findsOneWidget,
      );
      expect(moneyText('350,00'), findsWidgets);
      expect(find.text('Historique des actions'), findsOneWidget);
      expect(find.text('Plan d’apurement'), findsOneWidget);
      expect(
        find.text('3 mensualités de 120 € à compter du 5 janvier'),
        findsOneWidget,
      );
    });

    testWidgets('boutons d’action et sections', (tester) async {
      await _case(tester);
      expect(pill('Escalader'), findsOneWidget);
      expect(pill('Action'), findsOneWidget);
      expect(pill('Clôturer'), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);
      expect(find.text('Aucune note'), findsOneWidget);
      expect(find.byTooltip('Ajouter'), findsOneWidget);
      expect(find.text('Dossier de pièces'), findsOneWidget);
      expect(find.text('Aucun dossier de pièces généré.'), findsOneWidget);
    });

    testWidgets('dossier de pièces : numéro, total, pièces, transmissions', (
      tester,
    ) async {
      await _case(tester, server: _withBundle());
      expect(find.textContaining('EP-2026-0001'), findsWidgets);
      expect(
        find.textContaining(
          'Généré le 21 déc. 2026 · 4 pièces · transmis 2 fois',
        ),
        findsOneWidget,
      );
      expect(pill('Télécharger'), findsOneWidget);
      expect(pill('Transmettre'), findsOneWidget);
    });

    testWidgets('télécharger : lit le PDF du dossier de pièces', (
      tester,
    ) async {
      final (app, _) = await _case(tester, server: _withBundle());
      await tester.tap(pill('Télécharger'));
      await tester.pump(const Duration(milliseconds: 300));
      final downloads = app.api.calls.where((c) => c.method == 'DOWNLOAD');
      expect(
        downloads.single.path,
        '/org/$agencyOrgId/recovery/bundles/$recoveryBundleId/download',
      );
    });

    testWidgets('dossier clos : motif, date de fermeture, aucune action', (
      tester,
    ) async {
      await _case(tester, server: RecoveryApi()..caseDetail = _closed());
      expect(find.text('Clôturé'), findsOneWidget);
      expect(find.text('Fermé le'), findsOneWidget);
      expect(find.text('Motif'), findsOneWidget);
      expect(find.text('Payé intégralement'), findsOneWidget);
      expect(pill('Escalader'), findsNothing);
      expect(pill('Clôturer'), findsNothing);
      expect(find.byTooltip('Ajouter'), findsNothing);
      expect(find.byTooltip('Générer'), findsNothing);
    });

    testWidgets('comptable : lecture seule', (tester) async {
      await _case(
        tester,
        server: RecoveryApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('RC-2026-0001'), findsNWidgets(2));
      expect(pill('Escalader'), findsNothing);
      expect(pill('Action'), findsNothing);
      expect(find.byTooltip('Ajouter'), findsNothing);
      expect(find.byTooltip('Générer'), findsNothing);
    });

    testWidgets('erreur de chargement : message et reprise', (tester) async {
      final server = RecoveryApi();
      server.script['GET /recovery/cases/$recoveryCaseId'] = [
        apiProblem('agency/problem_transition_invalid', status: 500),
      ];
      await _case(tester, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Camille Hernandez'), findsOneWidget);
    });
  });

  group('escalade', () {
    testWidgets('phases suivantes, première préselectionnée, acte du jour', (
      tester,
    ) async {
      final (app, _) = await _case(tester);
      await tester.tap(pill('Escalader'));
      await tester.pumpAndSettle();
      expect(find.text('Escalader la phase'), findsOneWidget);
      expect(find.text('Relance'), findsOneWidget);
      expect(find.text('Mise en demeure'), findsOneWidget);
      expect(find.text('Contentieux (commissaire de justice)'), findsOneWidget);
      await tester.tap(find.text('Mise en demeure'));
      await tester.pumpAndSettle();
      await tester.enterText(
        _field('Ex. recommandé avec accusé de réception'),
        'LRAR du 22',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Escalader'));
      await tester.pumpAndSettle();
      final post = writesOf(app).single;
      expect(post.path, _actsPath());
      expect(post.body, {
        'type': 'formal_notice',
        'performed_on': '2026-12-22',
        'note': 'LRAR du 22',
      });
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Phase escaladée vers Mise en demeure'), findsOneWidget);
    });

    testWidgets('première phase proposée par défaut : relance', (tester) async {
      final (app, _) = await _case(tester);
      await tester.tap(pill('Escalader'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Escalader'));
      await tester.pumpAndSettle();
      expect(
        (writesOf(app).single.body! as Map<String, Object?>)['type'],
        'reminder',
      );
    });

    testWidgets('contentieux : escalade désactivée', (tester) async {
      final (app, _) = await _case(
        tester,
        server: RecoveryApi()
          ..acts = {
            recoveryCaseId: [
              ...RecoveryApi().acts[caseLitigationId]!.map(
                (act) => {...act, 'case_id': recoveryCaseId},
              ),
            ],
          },
      );
      await tester.tap(pill('Escalader'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Escalader la phase'), findsNothing);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('refus du serveur : message conservé à l’écran', (
      tester,
    ) async {
      final server = RecoveryApi();
      server.script['POST /recovery/cases/$recoveryCaseId/acts'] = [
        apiProblem('agency/problem_transition_invalid', status: 409),
      ];
      await _case(tester, server: server);
      await tester.tap(pill('Escalader'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Escalader'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Phase escaladée'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('ajout d’une action', () {
    testWidgets('champs, types, envoi avec clé d’idempotence', (tester) async {
      final (app, _) = await _case(tester);
      await tester.tap(pill('Action'));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter une action'), findsOneWidget);
      for (final type in [
        'Relance',
        'Mise en demeure',
        'Appel',
        'Courriel',
        'Visite',
        'Plan d’apurement',
        'Acte de commissaire de justice',
        'Note',
      ]) {
        expect(find.text(type), findsWidgets, reason: type);
      }
      expect(find.text('Réalisée le'), findsOneWidget);
      await tester.enterText(
        _field('Observations, contexte…'),
        'Promesse de paiement le 5 janvier',
      );
      await tester.enterText(_field('N° d’acte, de courrier…'), 'REF-42');
      await tester.tap(find.text('Enregistrer l’action'));
      await tester.pumpAndSettle();
      final post = writesOf(app).single;
      expect(post.path, _actsPath());
      expect(post.body, {
        'type': 'call',
        'performed_on': '2026-12-22',
        'note': 'Promesse de paiement le 5 janvier',
        'reference': 'REF-42',
      });
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Action enregistrée'), findsOneWidget);
    });

    testWidgets(
      'plan d’apurement : interrupteur, acte puis changement d’état',
      (tester) async {
        final (app, _) = await _case(tester);
        await tester.tap(pill('Action'));
        await tester.pumpAndSettle();
        expect(
          find.text('Passer le dossier en plan d’apurement'),
          findsNothing,
        );
        await tapLast(tester, 'Plan d’apurement');
        expect(
          find.text('Passer le dossier en plan d’apurement'),
          findsOneWidget,
        );
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Enregistrer l’action'));
        await tester.pumpAndSettle();
        final writes = writesOf(app);
        expect(writes.map((c) => c.path), [
          _actsPath(),
          '/org/$agencyOrgId/recovery/cases/$recoveryCaseId/status',
        ]);
        expect(
          (writes.first.body! as Map<String, Object?>)['type'],
          'payment_plan',
        );
        expect(writes.last.body, {'status': 'in_plan'});
      },
    );

    testWidgets('refus du serveur : aucune confirmation', (tester) async {
      final server = RecoveryApi();
      server.script['POST /recovery/cases/$recoveryCaseId/acts'] = [
        apiProblem('agency/problem_transition_invalid', status: 409),
      ];
      await _case(tester, server: server);
      await tester.tap(pill('Action'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer l’action'));
      await tester.pumpAndSettle();
      expect(find.text('Action enregistrée'), findsNothing);
    });
  });

  group('notes', () {
    testWidgets('note vide refusée sans requête', (tester) async {
      final (app, _) = await _case(tester);
      await tester.tap(find.byTooltip('Ajouter'));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter une note'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.text('La note ne peut pas être vide.'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('note enregistrée comme acte de type note', (tester) async {
      final (app, _) = await _case(tester);
      await tester.tap(find.byTooltip('Ajouter'));
      await tester.pumpAndSettle();
      await tester.enterText(
        _field('Observations, contexte du dossier…'),
        'Locataire joint par téléphone',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
      await tester.pumpAndSettle();
      final post = writesOf(app).single;
      expect(post.path, _actsPath());
      expect(post.body, {
        'type': 'note',
        'performed_on': '2026-12-22',
        'note': 'Locataire joint par téléphone',
      });
      expect(find.text('Note ajoutée'), findsOneWidget);
    });

    testWidgets('les notes du dossier s’affichent, la plus récente en tête', (
      tester,
    ) async {
      final server = RecoveryApi();
      final base = (server.acts[casePlanId]!).first;
      server.acts[casePlanId] = [
        {
          ...base,
          'id': 'n1',
          'type': 'note',
          'performed_on': '2026-12-10',
          'note': 'Première note',
        },
        {
          ...base,
          'id': 'n2',
          'type': 'note',
          'performed_on': '2026-12-15',
          'note': 'Seconde note',
        },
      ];
      await _case(tester, server: server);
      expect(find.text('Aucune note'), findsNothing);
      final first = tester.getTopLeft(find.text('Seconde note').first).dy;
      final second = tester.getTopLeft(find.text('Première note').first).dy;
      expect(first, lessThan(second));
    });
  });

  group('clôture', () {
    testWidgets('motif choisi : dossier clôturé', (tester) async {
      final (app, _) = await _case(tester);
      await tester.tap(pill('Clôturer'));
      await tester.pumpAndSettle();
      expect(find.text('Clôturer le dossier'), findsWidgets);
      await tapText(tester, 'Choisir');
      expect(find.text('Payé intégralement'), findsOneWidget);
      expect(find.text('Locataire insolvable'), findsNothing);
      expect(
        find.textContaining('Un dossier clôturé ne peut plus être rouvert'),
        findsOneWidget,
      );
      await tester.tap(find.text('Payé intégralement'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Clôturer le dossier'),
      );
      await tester.pumpAndSettle();
      final post = writesOf(app).single;
      expect(
        post.path,
        '/org/$agencyOrgId/recovery/cases/$recoveryCaseId/status',
      );
      expect(post.body, {'status': 'closed', 'reason': 'Payé intégralement'});
      expect(find.text('Dossier clôturé'), findsOneWidget);
    });

    testWidgets('irrécouvrable : motifs propres et précision libre', (
      tester,
    ) async {
      final (app, _) = await _case(tester);
      await tester.tap(pill('Clôturer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Irrécouvrable'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Choisir');
      expect(find.text('Locataire insolvable'), findsOneWidget);
      expect(find.text('Payé intégralement'), findsNothing);
      await tapText(tester, 'Locataire insolvable');
      expect(find.text('Locataire insolvable'), findsNWidgets(2));
      await tester.enterText(_field('Motif libre'), 'Faillite personnelle');
      await tester.tap(
        find.widgetWithText(FilledButton, 'Clôturer le dossier'),
      );
      await tester.pumpAndSettle();
      expect(writesOf(app).single.body, {
        'status': 'uncollectible',
        'reason': 'Faillite personnelle',
      });
    });

    testWidgets('sans motif : le résultat sert de motif', (tester) async {
      final (app, _) = await _case(tester);
      await tester.tap(pill('Clôturer'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Clôturer le dossier'),
      );
      await tester.pumpAndSettle();
      expect(writesOf(app).single.body, {
        'status': 'closed',
        'reason': 'Clôturé',
      });
    });
  });

  group('dossier de pièces', () {
    testWidgets('générer', (tester) async {
      final (app, _) = await _case(tester);
      await tester.tap(find.byTooltip('Générer'));
      await tester.pumpAndSettle();
      final post = writesOf(app).single;
      expect(
        post.path,
        '/org/$agencyOrgId/recovery/cases/$recoveryCaseId/bundles',
      );
      expect(find.text('Dossier de pièces généré'), findsOneWidget);
    });

    testWidgets('transmettre à un commissaire existant', (tester) async {
      final (app, _) = await _case(tester, server: _withBundle());
      await tester.tap(pill('Transmettre'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Choisir un commissaire');
      await tapText(tester, '[TEST] Étude Martin mobile');
      await tapText(tester, '15 jours');
      await tapText(tester, 'Envoyer le lien');
      final post = writesOf(app).single;
      expect(
        post.path,
        '/org/$agencyOrgId/recovery/bundles/$recoveryBundleId/transmissions',
      );
      expect(post.body, {'recipient_party_id': bailiffId, 'valid_days': 15});
      expect(find.textContaining('Lien sécurisé envoyé à'), findsOneWidget);
      expect(find.textContaining('valable 15 jours'), findsOneWidget);
    });

    testWidgets('commissaire créé : sélectionné puis destinataire du lien', (
      tester,
    ) async {
      final (app, _) = await _case(tester, server: _withBundle());
      await tester.tap(pill('Transmettre'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Ajouter un commissaire de justice');
      await tester.enterText(
        _field('Ex. : SCP Martin & associés'),
        'Étude Durand',
      );
      await tester.enterText(
        _field('Ex. : etude@martin-huissiers.fr'),
        'etude@durand.test',
      );
      await tapText(tester, 'Enregistrer le contact');
      await tapText(tester, 'Envoyer le lien');
      final writes = writesOf(app);
      final created =
          apiObject('agency/people/bailiff_created')['data']!
              as Map<String, Object?>;
      expect(writes.first.path, '/org/$agencyOrgId/parties');
      expect(
        (writes.last.body! as Map<String, Object?>)['recipient_party_id'],
        created['id'],
      );
    });

    testWidgets('sans destinataire : refus local', (tester) async {
      final (app, _) = await _case(tester, server: _withBundle());
      await tester.tap(pill('Transmettre'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Envoyer le lien');
      expect(find.text('Choisissez un destinataire.'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('révoquer et renvoyer un lien actif', (tester) async {
      final (app, _) = await _case(tester, server: _withBundle());
      await tapText(tester, 'Révoquer');
      expect(find.text('Révoquer le lien ?'), findsOneWidget);
      expect(writesOf(app), isEmpty);
      await tapText(tester, 'Conserver');
      expect(writesOf(app), isEmpty);
      await tapText(tester, 'Révoquer');
      await tapText(tester, 'Révoquer le lien');
      expect(
        writesOf(app).single.path,
        startsWith('/org/$agencyOrgId/recovery/transmissions/'),
      );
      expect(writesOf(app).single.path, endsWith('/revoke'));
      await tapText(tester, 'Renvoyer le lien');
      expect(writesOf(app).last.path, endsWith('/resend'));
    });
  });

  group('mise en page', () {
    testWidgets('320 px, texte à 200 %, actif avec dossier de pièces', (
      tester,
    ) async {
      await _case(
        tester,
        server: _withBundle(),
        size: const Size(320, 4000),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(pill('Clôturer'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('lien invalide : écran d’erreur de route', (tester) async {
      await openRecovery(
        tester,
        path: RouteName.agencyRecoveryCase,
        arguments: const ResourceArgs(''),
      );
      expect(find.text('Historique des actions'), findsNothing);
    });
  });
}
