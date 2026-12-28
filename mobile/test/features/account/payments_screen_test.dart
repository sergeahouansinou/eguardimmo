import 'dart:ui' show Size;

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'history_backend.dart';

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

void main() {
  testWidgets('liste les paiements avec titres, lieu, statuts et totaux', (
    tester,
  ) async {
    await openHistory(tester, RouteName.accountPayments, HistoryBackend());
    expect(find.text('Mes paiements'), findsOneWidget);
    expect(find.text('Payé en 2026'), findsOneWidget);
    expect(find.text(_eur(164000)), findsNWidgets(2));
    expect(find.text(_eur(132000)), findsOneWidget);
    expect(
      find.text('Loyers de novembre 2026 à décembre 2026'),
      findsOneWidget,
    );
    expect(find.text('Loyer de décembre 2026'), findsOneWidget);
    expect(find.text('Loyer de novembre 2026'), findsNWidgets(2));
    expect(find.text('Paiement de loyer'), findsOneWidget);
    expect(find.text('Appartement Marseille'), findsNWidgets(5));
    for (final status in [
      'Réussi',
      'En cours',
      'Échoué',
      'Annulé',
      'En attente',
    ]) {
      expect(find.text(status), findsWidgets);
    }
    expect(find.text('Carte bancaire · 5 nov. 2026'), findsOneWidget);
    expect(find.text('Carte bancaire · 4 nov. 2026'), findsOneWidget);
    expect(find.text('Prélèvement SEPA · 5 nov. 2026'), findsOneWidget);
    expect(find.text('Prélèvement SEPA · 12 nov. 2026'), findsOneWidget);
  });

  testWidgets('le filtre « Échoués » garde échoué et annulé seulement', (
    tester,
  ) async {
    await openHistory(tester, RouteName.accountPayments, HistoryBackend());
    await tapText(tester, 'Tous');
    await tapText(tester, 'Échoués');
    expect(find.text('Échoué'), findsOneWidget);
    expect(find.text('Annulé'), findsOneWidget);
    expect(find.text('Réussi'), findsNothing);
    expect(find.text('En attente'), findsNothing);
    await tapText(tester, 'Échoués');
    await tapText(tester, 'Réussis');
    expect(find.text('Réussi'), findsOneWidget);
    expect(find.text('Échoué'), findsNothing);
  });

  testWidgets('paiement échoué : motif traduit, ni annulation ni quittance', (
    tester,
  ) async {
    await openHistory(tester, RouteName.accountPayments, HistoryBackend());
    await tapText(tester, 'Échoué');
    expect(
      find.text('Provision insuffisante sur le compte débité.'),
      findsOneWidget,
    );
    expect(find.text('Mode de paiement'), findsOneWidget);
    expect(find.text('Confirmé le'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Annuler ce paiement'), findsNothing);
    expect(find.text('Voir la quittance'), findsNothing);
    await tapText(tester, 'Fermer');
    expect(find.text('Initié le'), findsNothing);
  });

  testWidgets('paiement réussi : date de confirmation et quittance', (
    tester,
  ) async {
    final app = await openHistory(
      tester,
      RouteName.accountPayments,
      HistoryBackend(),
    );
    await tapText(tester, 'Réussi');
    expect(find.text('Initié le'), findsOneWidget);
    expect(find.text('5 nov. 2026'), findsNWidgets(2));
    expect(find.text('Annuler ce paiement'), findsNothing);
    await tapText(tester, 'Voir la quittance');
    expect(app.router.current.name, RouteName.tenantDocuments);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.accountPayments);
  });

  testWidgets('annuler un paiement en attente appelle le serveur', (
    tester,
  ) async {
    final backend = HistoryBackend();
    await openHistory(tester, RouteName.accountPayments, backend);
    await tapText(tester, 'Paiement de loyer');
    await tapText(tester, 'Annuler ce paiement');
    expect(
      backend.calls('POST', '/tenant/online-payments/$pendingPaymentId/cancel'),
      hasLength(1),
    );
    expect(find.text('Paiement annulé'), findsOneWidget);
    expect(find.text('En attente'), findsNothing);
    expect(find.text('Annulé'), findsNWidgets(2));
  });

  testWidgets('paiement en cours de confirmation : pas d’annulation', (
    tester,
  ) async {
    await openHistory(tester, RouteName.accountPayments, HistoryBackend());
    await tapText(tester, 'Loyer de décembre 2026');
    expect(find.text('Initié le'), findsOneWidget);
    expect(find.text('Annuler ce paiement'), findsNothing);
  });

  testWidgets('aucun paiement : état vide', (tester) async {
    await openHistory(
      tester,
      RouteName.accountPayments,
      HistoryBackend(payments: 'account/empty_page'),
    );
    expect(find.text('Aucun paiement'), findsOneWidget);
    expect(
      find.text('Vos paiements en ligne apparaîtront ici.'),
      findsOneWidget,
    );
  });

  testWidgets('échec de lecture des échéances : erreur et nouvel essai', (
    tester,
  ) async {
    await openHistory(
      tester,
      RouteName.accountPayments,
      HistoryBackend(
        installmentsFailure: problem(500, 'server_error', 'Erreur serveur.'),
      ),
    );
    expect(find.text('Erreur serveur.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Loyer de novembre 2026'), findsNothing);
  });

  for (final (size, scale) in [
    (const Size(375, 812), 1.0),
    (const Size(320, 640), 1.0),
    (const Size(375, 812), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await openHistory(
        tester,
        RouteName.accountPayments,
        HistoryBackend(),
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Échoué');
      expect(tester.takeException(), isNull);
    });
  }
}
