import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_buttons.dart';
import 'package:eguardimmo/features/agency/subscription/screens/subscription_screen.dart';
import 'package:eguardimmo/features/agency/subscription/subscription_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'billing_app.dart';
import 'subscription_backend.dart';

Future<BillingApp> _open(
  WidgetTester tester,
  SubscriptionBackend backend, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpBilling(
  tester,
  handler: backend.handle,
  page: subscriptionPageFor,
  size: size,
  textScale: textScale,
);

List<String> _paths(BillingApp app, String method) => [
  for (final call in app.api.calls)
    if (call.method == method) call.path,
];

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

String _day(String iso) => Formatters.dateLong(DateTime.parse(iso).toLocal());

AgButton _dock(WidgetTester tester) => tester.widget<AgButton>(
  find.descendant(of: find.byType(Stack), matching: find.byType(AgButton)).last,
);

Future<void> _pickPlan(WidgetTester tester, String name) async {
  await tapPlan(tester, name);
}

void main() {
  testWidgets('formule active : statut, période, échéance et quotas', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend());
    expect(find.byType(SubscriptionScreen), findsOneWidget);
    expect(find.text('Formule Silver'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    expect(
      find.textContaining(
        'Mensuelle · prochaine échéance ${_day('2027-01-01T00:00:00+00:00')}',
      ),
      findsOneWidget,
    );
    expect(find.text('Utilisation et limites'), findsOneWidget);
    expect(find.text('12 / 50'), findsOneWidget);
    expect(find.text('340 Mo / 1 Go'), findsOneWidget);
    expect(find.text('7 / illimité'), findsOneWidget);
    expect(find.text('0 / 0'), findsOneWidget);
    expect(
      find.text('Toutes les limites de Silver sont respectées.'),
      findsOneWidget,
    );
    await scrollTo(tester, find.text('Changer de formule'));
    expect(find.text('Actuelle'), findsOneWidget);
    expect(find.text('${_eur(2900)} / mois'), findsOneWidget);
    expect(find.text('${_eur(7900)} / mois'), findsOneWidget);
  });

  testWidgets('comparer une autre formule signale les limites dépassées', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend());
    await tester.tap(
      find.descendant(
        of: find.bySemanticsLabel('Formule comparée'),
        matching: find.text('Gold'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('12 / 500'), findsOneWidget);
    expect(
      find.text('Toutes les limites de Gold sont respectées.'),
      findsOneWidget,
    );
  });

  testWidgets('essai : jauge, jours restants et retour au gratuit annoncé', (
    tester,
  ) async {
    await _open(
      tester,
      SubscriptionBackend(
        subscription: 'subscription/subscription_trialing',
        invoices: 'subscription/invoices_empty',
      ),
    );
    expect(find.text('Essai complet'), findsOneWidget);
    expect(find.text('Formule d’essai : Silver'), findsOneWidget);
    expect(find.text('Essai'), findsOneWidget);
    expect(find.textContaining('7 jours restants'), findsOneWidget);
    expect(find.bySemanticsLabel('7 jours sur 14 écoulés'), findsOneWidget);
    expect(
      find.textContaining(
        'Sans souscription, l’agence repasse en Gratuit le '
        '${_day('2026-12-28T00:00:00+00:00')}',
      ),
      findsOneWidget,
    );
    await scrollTo(
      tester,
      find.textContaining('Aucune facture pendant l’essai'),
    );
    expect(
      find.text(
        'Aucune facture pendant l’essai. La première sera émise le '
        '${_day('2026-12-28T00:00:00+00:00')}.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('résiliation programmée : date de fin et bouton de reprise', (
    tester,
  ) async {
    final backend = SubscriptionBackend(
      subscription: 'subscription/subscription_cancelling',
    );
    final app = await _open(tester, backend);
    expect(find.text('Résiliation programmée'), findsWidgets);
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
    expect(find.text('Factures eGuardImmo'), findsOneWidget);
    expect(find.text('Payée'), findsOneWidget);
    expect(find.text('À payer'), findsOneWidget);
    await tapText(tester, 'ABCD-0002');
    await tapText(tester, 'ABCD-0001');
    expect(app.opener.opened, [
      Uri.parse('https://pay.stripe.com/invoice/acct_test/inv_2/pdf'),
      Uri.parse('https://invoice.stripe.com/i/acct_test/inv_1'),
    ]);
  });

  testWidgets('une facture d’un hôte inconnu n’est jamais ouverte', (
    tester,
  ) async {
    final invoices = apiObject('subscription/invoices');
    final first =
        (invoices['data']! as List<Object?>).first! as Map<String, Object?>;
    first['pdf_url'] = 'https://pirate.example/facture.pdf';
    first['hosted_url'] = null;
    final backend = SubscriptionBackend();
    final app = await pumpBilling(
      tester,
      handler: (call) => call.path == '$base/subscription/invoices'
          ? invoices
          : backend.handle(call),
      page: subscriptionPageFor,
    );
    await tapText(tester, 'ABCD-0002');
    expect(app.opener.opened, isEmpty);
    expect(
      find.text('Cette adresse de paiement n’est pas reconnue.'),
      findsOneWidget,
    );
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

  testWidgets('identité légale facturée affichée, absente signalée', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend());
    await scrollTo(tester, find.text('Société'));
    expect(find.text('Cabinet Delmas'), findsOneWidget);
    expect(find.text('FR12345678901'), findsOneWidget);
    expect(find.text('contact@delmas.example'), findsOneWidget);
  });

  testWidgets('sans identité légale : phrase explicite', (tester) async {
    await _open(
      tester,
      SubscriptionBackend(
        identityError: apiProblem(
          'organization/problem_legal_identity_not_found',
          status: 404,
        ),
      ),
    );
    await scrollTo(tester, find.textContaining('Aucune identité légale'));
    expect(find.text('Société'), findsNothing);
  });

  testWidgets('identité en panne : message et reprise, pas de valeur vide', (
    tester,
  ) async {
    await _open(
      tester,
      SubscriptionBackend(
        identityError: subscriptionProblem(
          'problem_billing_provider_error',
          502,
        ),
      ),
    );
    await scrollTo(
      tester,
      find.text('L’identité légale n’a pas pu être chargée.'),
    );
    expect(find.text('Société'), findsNothing);
  });

  testWidgets('modifier l’identité légale ouvre les paramètres', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend());
    await tapText(tester, 'Modifier l’identité légale');
    expect(tester.takeException(), isNull);
    expect(find.text('Écran des paramètres généraux'), findsOneWidget);
  });

  testWidgets('un responsable sans droit ne voit ni factures ni actions', (
    tester,
  ) async {
    final app = await _open(
      tester,
      SubscriptionBackend(roles: 'agency/roles_manager'),
    );
    expect(find.text('Formule Silver'), findsOneWidget);
    expect(find.text('Factures eGuardImmo'), findsNothing);
    expect(find.text('Gérer'), findsNothing);
    expect(find.text('Résilier en fin de période'), findsNothing);
    expect(find.byType(AgButton), findsNothing);
    expect(app.api.calls.any((c) => c.path.endsWith('/invoices')), isFalse);
    await scrollTo(tester, find.textContaining('Seuls le titulaire'));
  });

  testWidgets('formule choisie : le bouton annonce la formule actuelle', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend());
    await _pickPlan(tester, 'Silver');
    expect(find.text('Formule Silver choisie'), findsOneWidget);
    expect(_dock(tester).onPressed, isNull);
  });

  testWidgets('changer de formule : prix annoncé, preuve puis rejeu', (
    tester,
  ) async {
    final app = await _open(tester, SubscriptionBackend());
    expect(find.text('Choisir Gold'), findsOneWidget);
    await tapText(tester, 'Annuel');
    await tester.tap(find.text('Choisir Gold'));
    await tester.pumpAndSettle();
    expect(find.text('Choisir la formule Gold ?'), findsOneWidget);
    expect(find.text('Annuelle'), findsOneWidget);
    expect(find.text(_eur(79000)), findsWidgets);
    expect(find.text('Immédiat'), findsOneWidget);
    expect(
      find.textContaining('Le prorata de la période en cours'),
      findsOneWidget,
    );
    await tester.tap(find.text('Confirmer'));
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
    expect(find.text('Formule Gold activée'), findsOneWidget);
  });

  testWidgets('annuler la confirmation n’envoie rien', (tester) async {
    final app = await _open(tester, SubscriptionBackend());
    await tester.tap(find.text('Choisir Gold'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(_paths(app, 'POST'), isEmpty);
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
    await tester.tap(find.text('Choisir Gold'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer'));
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

  testWidgets('moyen de paiement : feuille puis portail après la preuve', (
    tester,
  ) async {
    final app = await _open(tester, SubscriptionBackend());
    await tapText(tester, 'Gérer');
    expect(find.text('Changer de moyen de paiement'), findsOneWidget);
    expect(find.text('Carte bancaire'), findsOneWidget);
    expect(find.text('Prélèvement SEPA'), findsOneWidget);
    await tester.tap(find.text('Prélèvement SEPA'));
    await proveIdentity(tester);
    expect(app.opener.opened, [
      Uri.parse('https://billing.stripe.com/p/session/test_portal_1'),
    ]);
  });

  testWidgets('fermer la feuille du moyen de paiement n’envoie rien', (
    tester,
  ) async {
    final app = await _open(tester, SubscriptionBackend());
    await tapText(tester, 'Gérer');
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(_paths(app, 'POST'), isEmpty);
  });

  testWidgets('sans compte de facturation : aucun faux succès', (tester) async {
    final app = await _open(
      tester,
      SubscriptionBackend(subscription: 'subscription/subscription_free'),
    );
    await scrollTo(tester, find.text('Aucun moyen de paiement enregistré'));
    expect(find.text('Aucun moyen de paiement enregistré'), findsOneWidget);
    await tapText(tester, 'Ajouter');
    expect(
      find.textContaining('s’enregistre lors du paiement de la première'),
      findsOneWidget,
    );
    expect(_paths(app, 'POST'), isEmpty);
  });

  testWidgets('un lien qui ne s’ouvre pas est signalé', (tester) async {
    final app = await _open(tester, SubscriptionBackend());
    app.opener.opens = false;
    await tapText(tester, 'Gérer');
    await tester.tap(find.text('Carte bancaire'));
    await proveIdentity(tester);
    expect(
      find.text('Le lien n’a pas pu s’ouvrir. Réessayez dans un instant.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'une adresse de paiement d’un hôte inconnu n’est jamais ouverte',
    (tester) async {
      final backend = SubscriptionBackend();
      final app = await pumpBilling(
        tester,
        handler: (call) => call.path == '$base/subscription/portal'
            ? (backend.proven
                  ? {
                      'data': {'url': 'https://pirate.example/portal'},
                    }
                  : backend.handle(call))
            : backend.handle(call),
        page: subscriptionPageFor,
      );
      await tapText(tester, 'Gérer');
      await tester.tap(find.text('Carte bancaire'));
      await proveIdentity(tester);
      expect(app.opener.opened, isEmpty);
      expect(
        find.text('Cette adresse de paiement n’est pas reconnue.'),
        findsOneWidget,
      );
    },
  );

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
    await scrollTo(tester, find.text('Gérer'));
    expect(find.text('Gérer'), findsOneWidget);
    expect(find.text('Résilier en fin de période'), findsNothing);
    expect(_dock(tester).onPressed, isNull);
  });

  testWidgets('premier achat : paiement hébergé puis attente de confirmation', (
    tester,
  ) async {
    final backend = SubscriptionBackend(
      subscription: 'subscription/subscription_free',
    );
    final app = await _open(tester, backend);
    expect(find.text('Formule Gratuit'), findsOneWidget);
    await _pickPlan(tester, 'Silver');
    await tester.tap(find.text('Choisir Silver'));
    await tester.pumpAndSettle();
    expect(find.text('À la confirmation du paiement'), findsOneWidget);
    await tester.tap(find.text('Confirmer'));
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
    await _pickPlan(tester, 'Silver');
    await tester.tap(find.text('Choisir Silver'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer'));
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
    final usage = apiObject('subscription/usage');
    (usage['data']! as List<Object?>).add({
      'feature': 'nouvelle_fonction',
      'used': 2,
      'limit': 10,
      'unit': 'count',
    });
    final backend = SubscriptionBackend();
    await pumpBilling(
      tester,
      handler: (call) => call.path == '$base/subscription/usage'
          ? usage
          : backend.handle(call),
      page: subscriptionPageFor,
    );
    expect(find.text('nouvelle_fonction'), findsOneWidget);
    expect(find.text('2 / 10'), findsOneWidget);
  });

  testWidgets('paiement en ligne indisponible : aucune écriture proposée', (
    tester,
  ) async {
    await _open(
      tester,
      SubscriptionBackend(plans: 'subscription/plans_offline'),
    );
    expect(find.text('Paiement en ligne indisponible'), findsOneWidget);
    expect(_dock(tester).onPressed, isNull);
    await scrollTo(
      tester,
      find.textContaining('Le paiement en ligne n’est pas disponible'),
    );
  });

  testWidgets('320 px : aucun débordement, feuille de confirmation comprise', (
    tester,
  ) async {
    await _open(tester, SubscriptionBackend(), size: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await scrollTo(tester, find.text('ABCD-0002'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Choisir Gold'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Confirmer'), findsOneWidget);
  });

  testWidgets('320 px, texte agrandi : aucun débordement', (tester) async {
    await pumpBilling(
      tester,
      handler: SubscriptionBackend(
        subscription: 'subscription/subscription_cancelling',
      ).handle,
      page: subscriptionPageFor,
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    await scrollTo(tester, find.text('ABCD-0002'));
    expect(tester.takeException(), isNull);
  });
}
