import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/review_fixtures.dart';

const _ref = 'k3m7q9x2v8nb';
const _reportsPath = '/marketplace/listings/$_ref/reports';
const _success =
    'Signalement envoyé. Merci de nous aider à maintenir la qualité.';

FakeHandler _handler({Object? Function(RecordedCall)? report}) {
  return (call) {
    if (call.path == '/marketplace/listings/$_ref') {
      return {'data': Fixtures.listingDetail()};
    }
    if (call.path == '/marketplace/favorites') return Fixtures.page([]);
    if (call.path == '/marketplace/listings/$_ref/reviews/mine') {
      return problem(404, 'review_not_found', 'Aucun avis.');
    }
    if (call.path == '/marketplace/listings/$_ref/reviews') {
      return ReviewFixtures.page([], average: null, count: 0);
    }
    if (call.path == _reportsPath) {
      return report?.call(call) ??
          {
            'data': {
              'id': '0b4d3d6e-0000-4000-8000-0000000000aa',
              'target': 'listing',
              'reason': 'scam',
              'created_at': '2026-12-21T10:00:00+00:00',
            },
          };
    }
    return null;
  };
}

Future<void> _openActions(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Plus d’options'));
  await tester.pumpAndSettle();
}

Future<void> _openReport(WidgetTester tester) async {
  await _openActions(tester);
  await tester.ensureVisible(find.text('Signaler l’annonce'));
  await tester.tap(find.text('Signaler l’annonce'));
  await tester.pumpAndSettle();
}

Future<void> _pickReason(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Motif du signalement'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  const location = '/annonces/$_ref';

  testWidgets('menu ⋯ : avis, donner mon avis et signalement', (tester) async {
    await pumpApp(tester, handler: _handler(), location: location);
    await _openActions(tester);
    expect(find.text('Voir les avis'), findsOneWidget);
    expect(find.text('Consulter les avis des voyageurs'), findsOneWidget);
    expect(find.text('Donner mon avis'), findsOneWidget);
    expect(find.text('Signaler l’annonce'), findsOneWidget);
    expect(find.text('Contenu inapproprié ou frauduleux'), findsOneWidget);
  });

  testWidgets('menu ⋯ : « Voir les avis » ouvre la liste', (tester) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    await _openActions(tester);
    await tester.tap(find.text('Voir les avis'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.listingReviews);
    expect(find.text('Avis clients'), findsOneWidget);
  });

  testWidgets('menu ⋯ : « Donner mon avis » ouvre la feuille d’avis', (
    tester,
  ) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    await _openActions(tester);
    await tester.tap(find.text('Donner mon avis'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.listingReviews);
    expect(find.text('Votre note *'), findsOneWidget);
  });

  group('signalement', () {
    testWidgets('motif obligatoire, détails exigés pour « Autre raison »', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _handler(),
        location: location,
      );
      await _openReport(tester);
      expect(find.text('Signaler cette annonce'), findsOneWidget);
      expect(
        find.text(
          'Votre signalement sera examiné par notre équipe de modération.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      expect(find.text('Choisissez un motif.'), findsOneWidget);

      await _pickReason(tester, 'Autre raison');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      expect(
        find.text('La description est requise pour « Autre raison ».'),
        findsOneWidget,
      );
      expect(app.api.calls.where((call) => call.path == _reportsPath), isEmpty);
    });

    testWidgets('envoi : annonce, motif et message de confirmation', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _handler(),
        location: location,
      );
      await _openReport(tester);
      await _pickReason(tester, 'Arnaque ou escroquerie');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();

      final call = app.api.calls.lastWhere((c) => c.path == _reportsPath);
      expect(call.body, {'target': 'listing', 'reason': 'scam'});
      expect(find.text(_success), findsOneWidget);
      expect(find.text('Signaler cette annonce'), findsNothing);
    });

    testWidgets('agence et détails : corps complet', (tester) async {
      final app = await pumpApp(
        tester,
        handler: _handler(),
        location: location,
      );
      await _openReport(tester);
      await tester.tap(find.text('Cette agence'));
      await tester.pumpAndSettle();
      expect(find.text('Signaler cette agence'), findsOneWidget);

      await _pickReason(tester, 'Autre raison');
      await tester.enterText(
        find.byType(TextField),
        'Numéro de téléphone injoignable.',
      );
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();

      final call = app.api.calls.lastWhere((c) => c.path == _reportsPath);
      expect(call.body, {
        'target': 'agency',
        'reason': 'other',
        'details': 'Numéro de téléphone injoignable.',
      });
    });

    testWidgets('déjà signalé : avertissement, pas d’erreur bloquante', (
      tester,
    ) async {
      await pumpApp(
        tester,
        handler: _handler(
          report: (_) => problem(
            409,
            'report_already_submitted',
            'Vous avez déjà signalé ce contenu.',
          ),
        ),
        location: location,
      );
      await _openReport(tester);
      await _pickReason(tester, 'Informations mensongères');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      expect(find.text('Vous avez déjà signalé ce contenu.'), findsOneWidget);
      expect(find.text('Signaler cette annonce'), findsNothing);
    });

    testWidgets('refus du serveur : message dans la feuille', (tester) async {
      await pumpApp(
        tester,
        handler: _handler(
          report: (_) => problem(
            403,
            'report_forbidden',
            'Vous ne pouvez pas signaler votre propre annonce.',
          ),
        ),
        location: location,
      );
      await _openReport(tester);
      await _pickReason(tester, 'Arnaque ou escroquerie');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Vous ne pouvez pas signaler votre propre annonce.'),
        findsOneWidget,
      );
      expect(find.text('Signaler cette annonce'), findsOneWidget);
    });

    testWidgets('déconnecté : mène à la connexion, rien n’est envoyé', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _handler(),
        location: location,
        signedIn: false,
      );
      await _openActions(tester);
      await tester.tap(find.text('Signaler l’annonce'));
      await tester.pumpAndSettle();
      expect(find.text('Signaler cette annonce'), findsNothing);
      expect(app.api.calls.where((c) => c.path == _reportsPath), isEmpty);
    });

    testWidgets('320 px, texte à 200 % : aucun débordement', (tester) async {
      await pumpApp(
        tester,
        handler: _handler(),
        location: location,
        size: const Size(320, 640),
        textScale: 2,
      );
      await _openReport(tester);
      expect(find.text('Signaler cette annonce'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
