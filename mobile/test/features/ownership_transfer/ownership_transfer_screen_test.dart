import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/agency_api.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';
import 'ownership_transfer_backend.dart';

const _withId = '${RouteName.ownershipTransfer}/$transferId';

final _agency = Fixtures.organizationProfile(
  kind: 'agency',
  name: 'Agence du Port',
  id: transferOrganizationId,
);

Future<Harness> _open(
  WidgetTester tester,
  OwnershipTransferBackend backend, {
  String location = _withId,
  bool signedIn = true,
  List<Map<String, Object?>>? profiles,
  Size size = const Size(390, 1400),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: (call) => backend.handle(call) ?? agencyApi(call) ?? tenantApi(call),
  location: location,
  signedIn: signedIn,
  profiles: profiles,
  size: size,
  textScale: textScale,
  now: transferNow,
  disableAnimations: true,
);

void main() {
  testWidgets('en attente : agence, titulaires, détail, note et pied', (
    tester,
  ) async {
    final backend = OwnershipTransferBackend(current: transferJson());
    await _open(tester, backend);

    expect(find.text('Transfert de propriété'), findsOneWidget);
    expect(find.text('Agence du Port'), findsOneWidget);
    expect(find.text('En attente'), findsOneWidget);
    expect(find.text('Propriétaire actuel'), findsOneWidget);
    expect(find.text('Awa Diallo'), findsOneWidget);
    expect(find.text('zoe60@example.org'), findsOneWidget);
    expect(find.text('Titulaire'), findsOneWidget);
    expect(find.text('Nouveau propriétaire'), findsOneWidget);
    expect(find.text('Marc Chevalier'), findsOneWidget);
    expect(find.text('agnes.rossi@example.net'), findsOneWidget);
    expect(find.text('Vous'), findsOneWidget);
    expect(find.text('AD'), findsOneWidget);
    expect(find.text('MC'), findsOneWidget);
    expect(find.text('Expire'), findsOneWidget);
    expect(find.text('dans 7 jours'), findsOneWidget);
    expect(find.text('Raison'), findsNothing);
    expect(find.text('Initié le'), findsOneWidget);
    expect(find.textContaining('22 déc. 2026 à '), findsOneWidget);
    expect(
      find.text(
        'En acceptant, vous devenez titulaire de l’agence : accès, abonnement et facturation passent sous votre responsabilité.',
      ),
      findsOneWidget,
    );
    expect(find.text('Accepter'), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);
    expect(find.text('Ouvrir l’agence'), findsNothing);
    expect(backend.reads.single.path, '/me/ownership-transfers/$transferId');
  });

  testWidgets('la raison du titulaire s’affiche quand il en a donné une', (
    tester,
  ) async {
    final backend = OwnershipTransferBackend(
      current: transferJson(reason: 'Départ à la retraite du titulaire'),
    );
    await _open(tester, backend);

    expect(find.text('Raison'), findsOneWidget);
    expect(find.text('Départ à la retraite du titulaire'), findsOneWidget);
  });

  testWidgets('sans identifiant : charge le transfert qui attend la réponse', (
    tester,
  ) async {
    final backend = OwnershipTransferBackend(current: transferJson());
    await _open(tester, backend, location: RouteName.ownershipTransfer);

    expect(backend.reads.single.path, '/me/ownership-transfers');
    expect(find.text('Marc Chevalier'), findsOneWidget);
    expect(find.text('Accepter'), findsOneWidget);
  });

  testWidgets('aucun transfert : état vide honnête', (tester) async {
    await _open(
      tester,
      OwnershipTransferBackend(),
      location: RouteName.ownershipTransfer,
    );

    expect(find.text('Aucun transfert en attente'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
  });

  testWidgets('transfert d’autrui ou inconnu : le message du serveur', (
    tester,
  ) async {
    await _open(tester, OwnershipTransferBackend());

    expect(
      find.text('Ce transfert n’existe pas ou ne vous concerne pas.'),
      findsOneWidget,
    );
    expect(find.text('Accepter'), findsNothing);
  });

  testWidgets('panne de chargement : message et reprise', (tester) async {
    final backend = OwnershipTransferBackend(current: transferJson())
      ..readFailure = problem(500, 'server_error', 'Service indisponible.');
    await _open(tester, backend);

    expect(find.text('Service indisponible.'), findsOneWidget);
    backend.readFailure = null;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Marc Chevalier'), findsOneWidget);
  });

  testWidgets('accepté : résultat et « Ouvrir l’agence »', (tester) async {
    final backend = OwnershipTransferBackend(
      current: transferJson(
        status: 'accepted',
        respondedAt: '2026-12-22T22:30:00+00:00',
      ),
    );
    await _open(tester, backend);

    expect(find.text('Accepté'), findsOneWidget);
    expect(find.text('Traité'), findsOneWidget);
    expect(
      find.text(
        'L’agence vous appartient désormais. Awa Diallo a été notifié.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ouvrir l’agence'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
    expect(
      find.text(
        'En acceptant, vous devenez titulaire de l’agence : accès, abonnement et facturation passent sous votre responsabilité.',
      ),
      findsNothing,
    );
  });

  testWidgets('refusé : résultat avec le motif, aucun pied', (tester) async {
    final backend = OwnershipTransferBackend(
      current: transferJson(
        status: 'refused',
        refusalReason: 'Je ne souhaite pas reprendre l’agence',
        respondedAt: '2026-12-22T22:30:00+00:00',
      ),
    );
    await _open(tester, backend);

    expect(find.text('Refusé'), findsOneWidget);
    expect(
      find.text('Transfert refusé. Le propriétaire actuel a été notifié.'),
      findsOneWidget,
    );
    expect(find.text('Motif du refus'), findsOneWidget);
    expect(find.text('Je ne souhaite pas reprendre l’agence'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
    expect(find.text('Ouvrir l’agence'), findsNothing);
  });

  testWidgets('expiré et annulé : dit pourquoi, sans action possible', (
    tester,
  ) async {
    final expired = OwnershipTransferBackend(
      current: transferJson(status: 'expired'),
    );
    await _open(tester, expired);
    expect(find.text('Expiré'), findsNWidgets(2));
    expect(
      find.text(
        'Ce transfert a expiré sans réponse. Le propriétaire actuel reste titulaire.',
      ),
      findsOneWidget,
    );
    expect(find.text('Accepter'), findsNothing);

    final cancelled = OwnershipTransferBackend(
      current: transferJson(status: 'cancelled'),
    );
    await _open(tester, cancelled);
    expect(find.text('Annulé'), findsOneWidget);
    expect(
      find.text('Ce transfert a été annulé par le propriétaire.'),
      findsOneWidget,
    );
    expect(find.text('Accepter'), findsNothing);
  });

  testWidgets('vu par l’ancien titulaire : aucune action de réponse', (
    tester,
  ) async {
    final backend = OwnershipTransferBackend(
      current: transferJson(viewer: 'owner'),
    );
    await _open(tester, backend);

    expect(find.text('Vous'), findsOneWidget);
    expect(find.text('Destinataire'), findsOneWidget);
    expect(
      find.text(
        'Marc Chevalier doit confirmer avec son mot de passe avant l’échéance. Vous restez titulaire d’ici là.',
      ),
      findsOneWidget,
    );
    expect(find.text('Accepter'), findsNothing);
    expect(find.text('Refuser'), findsNothing);
  });

  group('acceptation', () {
    testWidgets('mot de passe requis avant tout envoi', (tester) async {
      final backend = OwnershipTransferBackend(current: transferJson());
      await _open(tester, backend);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      expect(find.text('Confirmer la reprise de propriété'), findsOneWidget);
      expect(
        find.text(
          'Saisissez votre mot de passe pour confirmer : vous deviendrez propriétaire de cette agence.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      expect(find.text('Champ requis.'), findsOneWidget);
      expect(backend.accepted, isEmpty);
    });

    testWidgets('mauvais mot de passe : message, rien ne change', (
      tester,
    ) async {
      final backend = OwnershipTransferBackend(current: transferJson())
        ..acceptFailure = transferProblems.wrongPassword();
      await _open(tester, backend);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'mauvais');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
      expect(backend.accepted.single.body, {'password': 'mauvais'});
      expect(find.text('Confirmer la reprise de propriété'), findsOneWidget);
      expect(find.text('En attente'), findsOneWidget);
    });

    testWidgets('trop d’essais : l’attente annoncée par le serveur', (
      tester,
    ) async {
      final backend = OwnershipTransferBackend(current: transferJson())
        ..acceptFailure = const ApiException(
          statusCode: 429,
          message: 'Trop de tentatives.',
          code: 'too_many_attempts',
          retryAfterSeconds: 900,
        );
      await _open(tester, backend);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'password');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      expect(
        find.text('Trop de tentatives. Réessayez dans 15 min.'),
        findsOneWidget,
      );
    });

    testWidgets('transfert expiré entre-temps : message et écran rechargé', (
      tester,
    ) async {
      final backend = OwnershipTransferBackend(current: transferJson())
        ..acceptFailure = transferProblems.expired();
      await _open(tester, backend);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'password');
      backend.current = transferJson(status: 'expired');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Ce transfert a expiré : demandez au titulaire de le relancer.',
        ),
        findsOneWidget,
      );
      expect(backend.reads, hasLength(2));
    });

    testWidgets('bon mot de passe : accepté, toast, pied « Ouvrir l’agence »', (
      tester,
    ) async {
      final backend = OwnershipTransferBackend(current: transferJson());
      await _open(tester, backend);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'password');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      expect(backend.accepted.single.body, {'password': 'password'});
      expect(find.text('Confirmer la reprise de propriété'), findsNothing);
      expect(find.text('L’agence vous appartient désormais.'), findsOneWidget);
      expect(find.text('Accepté'), findsOneWidget);
      expect(find.text('Ouvrir l’agence'), findsOneWidget);
      expect(find.text('Accepter'), findsNothing);
      expect(find.text('password'), findsNothing);
    });

    testWidgets('« Ouvrir l’agence » active l’agence reprise', (tester) async {
      final backend = OwnershipTransferBackend(
        current: transferJson(
          status: 'accepted',
          respondedAt: '2026-12-22T22:30:00+00:00',
        ),
      );
      final app = await _open(tester, backend, profiles: [_agency]);

      await tester.tap(find.text('Ouvrir l’agence'));
      await tester.pumpAndSettle();

      expect(app.router.current.name, RouteName.agencyHome);
    });

    testWidgets('espace pas encore visible : message, pas de saut', (
      tester,
    ) async {
      final backend = OwnershipTransferBackend(
        current: transferJson(
          status: 'accepted',
          respondedAt: '2026-12-22T22:30:00+00:00',
        ),
      );
      final app = await _open(tester, backend);

      await tester.tap(find.text('Ouvrir l’agence'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Votre espace n’est pas encore disponible. Réessayez dans un instant.',
        ),
        findsOneWidget,
      );
      expect(app.router.current.name, isNot(RouteName.agencyHome));
    });
  });

  group('refus', () {
    testWidgets('sans raison : refusé, toast, plus d’action', (tester) async {
      final backend = OwnershipTransferBackend(current: transferJson());
      await _open(tester, backend);

      await tester.tap(find.text('Refuser'));
      await tester.pumpAndSettle();
      expect(find.text('Refuser le transfert'), findsOneWidget);
      expect(find.text('Raison (optionnel)'), findsOneWidget);
      await tester.tap(find.text('Refuser').last);
      await tester.pumpAndSettle();

      expect(backend.refused.single.body, <String, Object?>{});
      expect(find.text('Transfert refusé.'), findsOneWidget);
      expect(find.text('Refusé'), findsOneWidget);
      expect(find.text('Accepter'), findsNothing);
    });

    testWidgets('avec raison : envoyée au serveur et affichée', (tester) async {
      final backend = OwnershipTransferBackend(current: transferJson());
      await _open(tester, backend);

      await tester.tap(find.text('Refuser'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(EditableText),
        'Je ne souhaite pas reprendre l’agence',
      );
      await tester.tap(find.text('Refuser').last);
      await tester.pumpAndSettle();

      expect(backend.refused.single.body, {
        'reason': 'Je ne souhaite pas reprendre l’agence',
      });
      expect(find.text('Motif du refus'), findsOneWidget);
    });

    testWidgets('Annuler ferme la feuille sans rien envoyer', (tester) async {
      final backend = OwnershipTransferBackend(current: transferJson());
      await _open(tester, backend);

      await tester.tap(find.text('Refuser'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(find.text('Refuser le transfert'), findsNothing);
      expect(backend.refused, isEmpty);
      expect(find.text('Accepter'), findsOneWidget);
    });
  });

  testWidgets('déconnecté : l’écran dit de se connecter', (tester) async {
    final backend = OwnershipTransferBackend(current: transferJson());
    await _open(tester, backend, signedIn: false);

    expect(find.text('Accepter'), findsNothing);
    expect(backend.reads, isEmpty);
  });

  for (final (label, size, scale) in [
    ('375 px', const Size(375, 812), 1.0),
    ('320 px', const Size(320, 640), 1.0),
    ('320 px, texte ×2', const Size(320, 640), 2.0),
  ]) {
    for (final status in ['pending', 'accepted', 'refused']) {
      testWidgets('aucun débordement à $label ($status)', (tester) async {
        final backend = OwnershipTransferBackend(
          current: transferJson(
            status: status,
            reason: 'Départ à la retraite du titulaire',
            refusalReason: status == 'refused'
                ? 'Je ne souhaite pas reprendre l’agence'
                : null,
            respondedAt: status == 'pending'
                ? null
                : '2026-12-22T22:30:00+00:00',
          ),
        );
        await _open(tester, backend, size: size, textScale: scale);

        expect(find.text('Agence du Port'), findsOneWidget);
      });
    }
  }
}
