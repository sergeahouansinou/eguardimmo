import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/pro_application/models/pro_application.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/agency_api.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/pro_application_api.dart';
import '../../helpers/tenant_api.dart';

final _agency = Fixtures.organizationProfile(
  kind: 'agency',
  name: 'Agence Mandat Sud',
);

Future<Harness> _open(
  WidgetTester tester,
  ProApplicationBackend backend, {
  List<Map<String, Object?>>? profiles,
  bool signedIn = true,
  Size size = const Size(390, 1400),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: (call) => backend.handle(call) ?? agencyApi(call) ?? tenantApi(call),
  location: RouteName.proRequest,
  profiles: profiles,
  signedIn: signedIn,
  size: size,
  textScale: textScale,
  disableAnimations: true,
);

void main() {
  testWidgets('sans demande : état vide et accès à la découverte Pro', (
    tester,
  ) async {
    final app = await _open(tester, ProApplicationBackend());

    expect(find.text('Ma demande Pro'), findsOneWidget);
    expect(find.text('Aucune demande'), findsOneWidget);

    await tester.tap(find.text('Devenir Pro'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.proDiscovery);
  });

  testWidgets('en cours : reçue, délai moyen, suivi en trois étapes', (
    tester,
  ) async {
    final backend = ProApplicationBackend(current: proApplication());
    await _open(tester, backend);

    expect(find.text('Demande reçue'), findsOneWidget);
    expect(find.text('Formulaire envoyé à l’équipe…'), findsOneWidget);
    expect(find.text('Temps moyen : 24 à 48 heures'), findsOneWidget);
    expect(find.text('Suivi du dossier'), findsOneWidget);
    expect(find.text('Dossier envoyé'), findsOneWidget);
    expect(find.textContaining('22 nov. 2026 à '), findsOneWidget);
    expect(find.text('Vérification des documents'), findsOneWidget);
    expect(find.text('En cours · 24 à 48 h'), findsOneWidget);
    expect(find.text('Espace professionnel créé'), findsOneWidget);
    expect(find.text('Essai gratuit de 15 jours'), findsOneWidget);
    expect(find.text('Corriger et renvoyer'), findsNothing);
    expect(find.text('Accéder à mon espace'), findsNothing);
    expect(find.text('Points à corriger'), findsNothing);
  });

  testWidgets('en cours : le message tourne toutes les 5 secondes', (
    tester,
  ) async {
    await _open(tester, ProApplicationBackend(current: proApplication()));

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Validation du compte en cours…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('L’équipe analyse votre demande…'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    expect(find.text('Formulaire envoyé à l’équipe…'), findsOneWidget);
  });

  testWidgets('rejetée : points à corriger et « Corriger et renvoyer »', (
    tester,
  ) async {
    final backend = ProApplicationBackend(
      current: proApplication(
        status: 'rejected',
        issues: rejectedIssues,
        reviewedAt: '2026-11-23T12:00:00+00:00',
      ),
    );
    final app = await _open(tester, backend);

    expect(find.text('Demande non validée'), findsOneWidget);
    expect(
      find.text(
        'Votre demande n’a pas pu être validée. Vérifiez vos informations et soumettez-la à nouveau.',
      ),
      findsOneWidget,
    );
    expect(find.text('Refusée le 23 nov. 2026'), findsOneWidget);
    expect(find.text('En attente de correction'), findsOneWidget);
    expect(find.text('Points à corriger'), findsOneWidget);
    expect(find.text('Numéro SIREN non reconnu'), findsOneWidget);
    expect(find.text('Document d’existence illisible'), findsOneWidget);
    expect(find.text('Temps moyen : 24 à 48 heures'), findsNothing);

    await tester.tap(find.text('Corriger et renvoyer'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.proAssistant);
    final carried = app.router.current.arguments;
    expect(carried, isA<ProApplication>());
    expect((carried! as ProApplication).id, proApplicationId);
    expect(find.text('Étape 1 sur 5'), findsOneWidget);
  });

  testWidgets('approuvée : espace créé, essai et prochaines étapes', (
    tester,
  ) async {
    final backend = ProApplicationBackend(
      current: proApplication(
        status: 'approved',
        reviewedAt: '2026-11-23T12:00:00+00:00',
        organizationId: proOrganizationId,
        trialEndsAt: '2026-12-07T12:00:00+00:00',
      ),
    );
    await _open(tester, backend, profiles: [_agency]);

    expect(find.text('Votre agence est prête'), findsOneWidget);
    expect(find.text('Validée le 23 nov. 2026'), findsOneWidget);
    expect(find.text('Essai gratuit jusqu’au 7 déc. 2026'), findsOneWidget);
    expect(find.text('Agence Mandat Sud'), findsOneWidget);
    expect(
      find.text('Essai gratuit de 15 jours · jusqu’au 7 déc. 2026'),
      findsOneWidget,
    );
    expect(find.text('Essai'), findsOneWidget);
    expect(find.text('Prochaines étapes'), findsOneWidget);
    expect(find.text('Compléter l’identité légale'), findsOneWidget);
    expect(find.text('Inviter un collaborateur'), findsOneWidget);
    expect(find.text('Ajouter un premier bien'), findsOneWidget);
  });

  testWidgets('approuvée : « Accéder à mon espace » active l’agence créée', (
    tester,
  ) async {
    final backend = ProApplicationBackend(
      current: proApplication(
        status: 'approved',
        reviewedAt: '2026-11-23T12:00:00+00:00',
        organizationId: proOrganizationId,
        trialEndsAt: '2026-12-07T12:00:00+00:00',
      ),
    );
    final app = await _open(tester, backend, profiles: [_agency]);

    await tester.tap(find.text('Accéder à mon espace'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.agencyHome);
  });

  testWidgets('approuvée : une prochaine étape ouvre son écran dans l’agence', (
    tester,
  ) async {
    final backend = ProApplicationBackend(
      current: proApplication(
        status: 'approved',
        reviewedAt: '2026-11-23T12:00:00+00:00',
        organizationId: proOrganizationId,
        trialEndsAt: '2026-12-07T12:00:00+00:00',
      ),
    );
    final app = await _open(tester, backend, profiles: [_agency]);

    await tester.tap(find.text('Ajouter un premier bien'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.agencyPropertyForm);
  });

  testWidgets(
    'approuvée mais espace pas encore visible : message, pas de saut',
    (tester) async {
      final backend = ProApplicationBackend(
        current: proApplication(
          status: 'approved',
          organizationId: proOrganizationId,
          trialEndsAt: '2026-12-07T12:00:00+00:00',
        ),
      );
      final app = await _open(tester, backend);

      await tester.tap(find.text('Accéder à mon espace'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Votre espace n’est pas encore disponible. Réessayez dans un instant.',
        ),
        findsOneWidget,
      );
      expect(app.router.current.name, RouteName.proRequest);
    },
  );

  testWidgets('« Retour à l’accueil » ramène à Explorer', (tester) async {
    final app = await _open(
      tester,
      ProApplicationBackend(current: proApplication()),
    );

    await tester.tap(find.text('Retour à l’accueil'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.explore);
  });

  testWidgets('un échec de chargement propose de réessayer', (tester) async {
    final backend = ProApplicationBackend(current: proApplication());
    var failing = true;
    await pumpApp(
      tester,
      handler: (call) {
        if (call.path == '/organization-applications/current' && failing) {
          return problem(500, 'server_error', 'Service indisponible.');
        }
        return backend.handle(call) ?? tenantApi(call);
      },
      location: RouteName.proRequest,
      disableAnimations: true,
    );

    expect(find.text('Service indisponible.'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Demande reçue'), findsOneWidget);
  });

  testWidgets('déconnecté : invite à se connecter, sans appel à l’API', (
    tester,
  ) async {
    final backend = ProApplicationBackend(current: proApplication());
    final app = await _open(tester, backend, signedIn: false);

    expect(find.text('Demande reçue'), findsNothing);
    expect(
      app.api.calls.where((call) => call.path.startsWith('/organization')),
      isEmpty,
    );
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    for (final status in ['pending', 'rejected', 'approved']) {
      testWidgets('$status : aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        final backend = ProApplicationBackend(
          current: proApplication(
            status: status,
            issues: status == 'rejected' ? rejectedIssues : const [],
            reviewedAt: status == 'pending'
                ? null
                : '2026-11-23T12:00:00+00:00',
            organizationId: status == 'approved' ? proOrganizationId : null,
            trialEndsAt: status == 'approved'
                ? '2026-12-07T12:00:00+00:00'
                : null,
          ),
        );
        await _open(
          tester,
          backend,
          profiles: [_agency],
          size: Size(width, 700),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
