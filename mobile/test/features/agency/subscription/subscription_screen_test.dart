import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:eguardimmo/features/agency/subscription/screens/subscription_screen.dart';
import 'package:eguardimmo/features/agency/subscription/subscription_routes.dart';
import 'package:eguardimmo/features/agency/subscription/widgets/plans_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'billing_app.dart';
import 'subscription_backend.dart';

Future<BillingApp> _open(
  WidgetTester tester,
  SubscriptionBackend backend, {
  Size size = const Size(390, 844),
}) => pumpBilling(
  tester,
  handler: backend.handle,
  page: subscriptionPageFor,
  size: size,
);

List<String> _paths(BillingApp app, String method) => [
  for (final call in app.api.calls)
    if (call.method == method) call.path,
];

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

String _eurRound(int minor) => Formatters.moneyCompact(minor, currency: 'EUR');

String _day(String iso) => Formatters.dateLong(DateTime.parse(iso).toLocal());

void main() {
  testWidgets('formule active : statut, période, échéance et quotas', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend());
    expect(find.byType(SubscriptionScreen), findsOneWidget);
    expect(find.text('Silver'), findsWidgets);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('Mensuelle'), findsOneWidget);
    expect(
      find.text(_day('2027-01-01T00:00:00+00:00')),
      findsOneWidget,
      reason: 'prochaine échéance',
    );
    expect(find.text('12 sur 50'), findsOneWidget);
    expect(find.text('340 Mo sur 1024 Mo'), findsOneWidget);
    expect(find.text('7 · illimité'), findsOneWidget);
    expect(find.text('Non inclus dans votre formule'), findsOneWidget);
    await scrollTo(tester, find.text('Formules disponibles'));
    expect(
      find.descendant(
        of: find.byType(PlansSection),
        matching: find.text('Formule actuelle'),
      ),
      findsOneWidget,
    );
    expect(find.text(_eurRound(2900)), findsOneWidget);
    expect(
      find.text('HT par mois · ou ${_eurRound(29000)} HT par an'),
      findsWidgets,
    );
  });

  testWidgets('résiliation programmée : date de fin et bouton de reprise', (
    tester,
  ) async {
    final backend = SubscriptionBackend(
      subscription: 'subscription/subscription_cancelling',
    );
    final app = await _open(tester, backend);
    expect(find.text('Résiliation programmée'), findsOneWidget);
    expect(
      find.textContaining('se termine le ${_day('2027-01-01T00:00:00+00:00')}'),
      findsOneWidget,
    );
    expect(find.text('Résilier en fin de période'), findsNothing);
    await tapText(tester, 'Reprendre l’abonnement');
    await proveIdentity(tester);
    expect(
      _paths(app, 'POST').where((p) => p.endsWith('/resume')),
      hasLength(2),
    );
    expect(
      app.api.calls.any((c) => c.path == '/auth/reauthentication'),
      isTrue,
    );
    expect(find.text('Abonnement repris.'), findsOneWidget);
  });

  testWidgets('les factures s’ouvrent : PDF d’abord, page hébergée sinon', (
    tester,
  ) async {
    final app = await _open(tester, SubscriptionBackend());
    await scrollTo(tester, find.text('ABCD-0002'));
    expect(find.text('ABCD-0002'), findsOneWidget);
    expect(find.text('Payée'), findsOneWidget);
    expect(find.text('À payer'), findsOneWidget);
    await tapText(tester, 'ABCD-0002');
    await tapText(tester, 'ABCD-0001');
    expect(app.opener.opened, [
      Uri.parse('https://pay.stripe.com/invoice/acct_test/inv_2/pdf'),
      Uri.parse('https://invoice.stripe.com/i/acct_test/inv_1'),
    ]);
  });

  testWidgets('une panne du prestataire de paiement est affichée', (
    tester,
  ) async {
    await _open(
      tester,
      SubscriptionBackend(
        invoicesError: subscriptionProblem(
          'problem_billing_provider_error',
          502,
        ),
      ),
    );
    await scrollTo(tester, find.text('Réessayer'));
    expect(
      find.text(
        'Le service de paiement ne répond pas. Réessayez dans un instant.',
      ),
      findsOneWidget,
    );
    expect(find.text('Aucune facture pour le moment.'), findsNothing);
  });

  testWidgets('une liste de factures vide est dite vide', (tester) async {
    await _open(
      tester,
      SubscriptionBackend(invoices: 'subscription/invoices_empty'),
    );
    await scrollTo(tester, find.text('Aucune facture pour le moment.'));
  });

  testWidgets('un responsable sans droit ne voit ni factures ni actions', (
    tester,
  ) async {
    final app = await _open(
      tester,
      SubscriptionBackend(roles: 'agency/roles_manager'),
    );
    expect(find.text('Silver'), findsWidgets);
    expect(find.text('Factures'), findsNothing);
    expect(find.text('Moyen de paiement et facturation'), findsNothing);
    expect(find.text('Résilier en fin de période'), findsNothing);
    expect(app.api.calls.any((c) => c.path.endsWith('/invoices')), isFalse);
    await tapPlan(tester, 'Gold');
    expect(find.text('Confirmer le changement'), findsNothing);
  });

  testWidgets('changer de formule : prix annoncé, preuve puis rejeu', (
    tester,
  ) async {
    final app = await _open(tester, SubscriptionBackend());
    await tapPlan(tester, 'Gold');
    expect(find.text('${_eur(7900)} HT par mois'), findsOneWidget);
    expect(
      find.textContaining('Le prorata de la période en cours'),
      findsOneWidget,
    );
    expect(find.text('Illimité'), findsWidgets);
    expect(find.text('Non inclus'), findsNothing);
    await tester.tap(find.text('Annuelle'));
    await tester.pumpAndSettle();
    expect(find.text('${_eur(79000)} HT par an'), findsOneWidget);
    await tester.tap(find.text('Confirmer le changement'));
    await proveIdentity(tester);
    final changes = app.api.calls
        .where((c) => c.path.endsWith('/change'))
        .toList();
    expect(changes, hasLength(2));
    expect(changes.last.body, {'plan': 'gold', 'interval': 'year'});
    expect(
      app.api.calls.any((c) => c.path == '/auth/reauthentication'),
      isTrue,
    );
    expect(find.text('Formule modifiée.'), findsOneWidget);
  });

  testWidgets('une écriture refusée par le serveur affiche son message', (
    tester,
  ) async {
    await _open(
      tester,
      SubscriptionBackend(
        requiresProof: false,
        writeError: subscriptionProblem('problem_subscription_not_paid', 409),
      ),
    );
    await tapPlan(tester, 'Gold');
    await tester.tap(find.text('Confirmer le changement'));
    await tester.pumpAndSettle();
    expect(
      find.text('Cet abonnement n’a pas de formule payante à modifier.'),
      findsOneWidget,
    );
  });

  testWidgets('résilier : confirmation avec la date, preuve puis envoi', (
    tester,
  ) async {
    final app = await _open(tester, SubscriptionBackend());
    await tapText(tester, 'Résilier en fin de période');
    expect(find.text('Résilier l’abonnement ?'), findsOneWidget);
    expect(
      find.textContaining(_day('2027-01-01T00:00:00+00:00')),
      findsWidgets,
    );
    await tester.tap(find.text('Résilier'));
    await proveIdentity(tester);
    expect(
      _paths(app, 'POST').where((p) => p.endsWith('/cancel')),
      hasLength(2),
    );
    expect(find.text('Résiliation programmée.'), findsOneWidget);
  });

  testWidgets('conserver l’abonnement n’envoie rien', (tester) async {
    final app = await _open(tester, SubscriptionBackend());
    await tapText(tester, 'Résilier en fin de période');
    await tester.tap(find.text('Conserver'));
    await tester.pumpAndSettle();
    expect(_paths(app, 'POST'), isEmpty);
  });

  testWidgets('le portail de facturation s’ouvre après la preuve', (
    tester,
  ) async {
    final app = await _open(tester, SubscriptionBackend());
    await tapText(tester, 'Moyen de paiement et facturation');
    await proveIdentity(tester);
    expect(app.opener.opened, [
      Uri.parse('https://billing.stripe.com/p/session/test_portal_1'),
    ]);
  });

  testWidgets('un lien qui ne s’ouvre pas est signalé', (tester) async {
    final app = await _open(tester, SubscriptionBackend());
    app.opener.opens = false;
    await tapText(tester, 'Moyen de paiement et facturation');
    await proveIdentity(tester);
    expect(
      find.text('Le lien n’a pas pu s’ouvrir. Réessayez dans un instant.'),
      findsOneWidget,
    );
  });

  testWidgets('un compte sans 2FA est invité à l’activer', (tester) async {
    await _open(
      tester,
      SubscriptionBackend(
        writeError: subscriptionProblem('problem_two_factor_required', 403),
      ),
    );
    await tapText(tester, 'Résilier en fin de période');
    await tester.tap(find.text('Résilier'));
    await tester.pumpAndSettle();
    expect(
      find.text('Activez la double authentification pour gérer l’abonnement.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Activer la double authentification'));
    await tester.pumpAndSettle();
    expect(find.text('Écran de double authentification'), findsOneWidget);
  });

  testWidgets('sans abonnement : état explicite, pas d’erreur', (tester) async {
    final app = await _open(
      tester,
      SubscriptionBackend(
        subscriptionError: subscriptionProblem(
          'problem_subscription_not_found',
          404,
        ),
      ),
    );
    expect(
      find.text('Aucun abonnement associé à cette agence.'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsNothing);
    expect(app.api.calls.any((c) => c.path.endsWith('/plans')), isFalse);
  });

  testWidgets('une panne de lecture propose de réessayer', (tester) async {
    await _open(
      tester,
      SubscriptionBackend(
        subscriptionError: subscriptionProblem(
          'problem_billing_provider_error',
          502,
        ),
      ),
    );
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('impayé : portail proposé, pas de changement de formule', (
    tester,
  ) async {
    await _open(
      tester,
      SubscriptionBackend(subscription: 'subscription/subscription_past_due'),
    );
    expect(find.text('Impayé'), findsOneWidget);
    expect(find.text('Moyen de paiement et facturation'), findsOneWidget);
    expect(find.text('Résilier en fin de période'), findsNothing);
    await tapPlan(tester, 'Gold');
    expect(find.text('Confirmer le changement'), findsNothing);
  });

  testWidgets('premier achat : paiement hébergé puis attente de confirmation', (
    tester,
  ) async {
    final backend = SubscriptionBackend(
      subscription: 'subscription/subscription_free',
    );
    final app = await _open(tester, backend);
    expect(find.text('Gratuit'), findsWidgets);
    await tapPlan(tester, 'Silver');
    expect(find.text('Souscrire et payer'), findsOneWidget);
    await tester.tap(find.text('Souscrire et payer'));
    await proveIdentity(tester);
    final checkouts = app.api.calls
        .where((c) => c.path.endsWith('/hosted-checkout'))
        .toList();
    expect(checkouts.last.body, {'plan': 'silver', 'interval': 'month'});
    expect(app.opener.opened, [
      Uri.parse('https://checkout.stripe.com/c/pay/cs_test_hosted_1'),
    ]);
    expect(
      find.textContaining('En attente de confirmation du paiement'),
      findsOneWidget,
    );

    backend.subscription = 'subscription/subscription_active';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('En attente de confirmation du paiement'),
      findsNothing,
    );
    expect(find.text('Actif'), findsOneWidget);
  });

  testWidgets('le bouton Actualiser relit l’abonnement tant que non payé', (
    tester,
  ) async {
    final backend = SubscriptionBackend(
      subscription: 'subscription/subscription_free',
    );
    final app = await _open(tester, backend);
    await tapPlan(tester, 'Silver');
    await tester.tap(find.text('Souscrire et payer'));
    await proveIdentity(tester);
    final before = app.api.calls
        .where((c) => c.method == 'GET' && c.path == '$base/subscription')
        .length;
    await tapText(tester, 'Actualiser');
    final after = app.api.calls
        .where((c) => c.method == 'GET' && c.path == '$base/subscription')
        .length;
    expect(after, before + 1);
    expect(
      find.textContaining('En attente de confirmation du paiement'),
      findsOneWidget,
    );
  });

  testWidgets('une clé de fonction inconnue est affichée telle quelle', (
    tester,
  ) async {
    final plans = apiObject('subscription/plans');
    final data = plans['data']! as List<Object?>;
    final silver = data.first! as Map<String, Object?>;
    (silver['entitlements']! as List<Object?>).add({
      'feature': 'nouvelle_fonction',
      'enabled': true,
      'limit': null,
    });
    final backend = SubscriptionBackend();
    final app = await pumpBilling(
      tester,
      handler: (call) => call.path == '$base/subscription/plans'
          ? plans
          : backend.handle(call),
      page: subscriptionPageFor,
    );
    expect(app.api.calls, isNotEmpty);
    await tapPlan(tester, 'Silver');
    expect(find.text('nouvelle_fonction'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppSheet), matching: find.text('Biens')),
      findsOneWidget,
    );
    expect(find.text('Non inclus'), findsOneWidget);
  });

  testWidgets('paiement en ligne indisponible : aucune écriture proposée', (
    tester,
  ) async {
    await _open(
      tester,
      SubscriptionBackend(plans: 'subscription/plans_offline'),
    );
    expect(
      find.textContaining('Le paiement en ligne n’est pas disponible'),
      findsOneWidget,
    );
    await tapPlan(tester, 'Silver');
    expect(find.text('Confirmer le changement'), findsNothing);
  });

  testWidgets('320 px : aucun débordement, feuille de formule comprise', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend(), size: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await scrollTo(tester, find.text('ABCD-0002'));
    expect(tester.takeException(), isNull);
    await tapPlan(tester, 'Gold');
    expect(tester.takeException(), isNull);
    expect(find.text('Confirmer le changement'), findsOneWidget);
  });

  testWidgets('320 px, texte agrandi : aucun débordement', (tester) async {
    await pumpBilling(
      tester,
      handler: SubscriptionBackend(
        subscription: 'subscription/subscription_cancelling',
      ).handle,
      page: subscriptionPageFor,
      size: const Size(320, 640),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
    await scrollTo(tester, find.text('ABCD-0002'));
    expect(tester.takeException(), isNull);
  });
}
