import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:eguardimmo/features/agency/money/rent/models/payment_commands.dart';
import 'package:eguardimmo/features/agency/money/rent/rent_route_names.dart';
import 'package:eguardimmo/features/agency/money/rent/rent_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'rent_fixtures.dart';

Future<({FakeApiClient api, RentApi server})> _open(
  WidgetTester tester,
  String route, {
  Object? arguments,
  RentApi? server,
  Size size = const Size(320, 900),
  double textScale = 1,
}) async {
  final backend = server ?? RentApi();
  final api = FakeApiClient(backend.call);
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Route<Object?> generate(RouteSettings settings) => MaterialPageRoute<Object?>(
    settings: settings,
    builder: (_) =>
        rentPageWith(
          settings.name,
          settings.arguments,
          ({required providers, required child}) => Builder(
            builder: (context) => MultiProvider(
              providers: providers(context, agencyOrgId),
              child: child,
            ),
          ),
        ) ??
        const SizedBox.shrink(),
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<FileSharer>.value(value: FakeFileSharer()),
        Provider<MediaCache>.value(value: MemoryMediaCache()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: route,
        onGenerateInitialRoutes: (_) => [
          generate(RouteSettings(name: route, arguments: arguments)),
        ],
        onGenerateRoute: generate,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (api: api, server: backend);
}

void main() {
  testWidgets('loyers du mois : totaux, onglets et échéance à 320 px', (
    tester,
  ) async {
    await _open(tester, MoneyRoutes.rentOverview);
    expect(tester.takeException(), isNull);
    expect(find.text('Camille Hernandez'), findsWidgets);
    expect(find.textContaining('350'), findsWidgets);
  });

  testWidgets('loyers du mois : texte agrandi sans débordement', (
    tester,
  ) async {
    await _open(tester, MoneyRoutes.rentOverview, textScale: 1.6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('échéances : locataire nommé, ouverture de la fiche', (
    tester,
  ) async {
    final opened = await _open(tester, MoneyRoutes.installments);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Camille Hernandez').first);
    await tester.pumpAndSettle();
    expect(find.text('Loyer de décembre 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      opened.api.calls.map((c) => c.path),
      contains('$rentBase/installments/$installmentId'),
    );
  });

  testWidgets(
    'fiche échéance : actions selon le statut, annulation avec motif',
    (tester) async {
      final server = RentApi(
        onWrite: (call) => {'data': installmentJson(status: 'cancelled')},
      );
      final opened = await _open(
        tester,
        RentRoutes.installment,
        arguments: const ResourceArgs(installmentId),
        server: server,
      );
      expect(find.text('Enregistrer un paiement'), findsOneWidget);
      final cancel = find.text('Annuler l’échéance');
      await tester.scrollUntilVisible(cancel, 200);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Bail résilié');
      await tester.pump();
      await tester.tap(find.text('Annuler l’échéance').last);
      await tester.pumpAndSettle();
      final posts = opened.api.calls.where((c) => c.method == 'POST');
      expect(posts.single.body, {'reason': 'Bail résilié'});
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('paiements : liste puis fiche avec imputation', (tester) async {
    await _open(tester, MoneyRoutes.payments);
    expect(find.text('Camille Hernandez'), findsWidgets);
    await tester.tap(find.text('Camille Hernandez').first);
    await tester.pumpAndSettle();
    expect(find.text('VIR-TEST-1'), findsOneWidget);
    expect(find.text('Imputation sur les échéances'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nouveau paiement : validation, puis envoi du montant saisi', (
    tester,
  ) async {
    final server = RentApi(
      onWrite: (call) => {
        'data': paymentJson(receipts: {installmentId: 'issued'}),
      },
    );
    final opened = await _open(
      tester,
      RentRoutes.newPayment,
      arguments: const PaymentTarget(leaseId: leaseId),
      server: server,
    );
    expect(find.text('Enregistrer le paiement'), findsOneWidget);
    await tester.tap(find.text('Enregistrer le paiement'));
    await tester.pumpAndSettle();
    expect(opened.api.calls.where((c) => c.method == 'POST'), isEmpty);
    await tester.tap(find.textContaining('Solder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer le paiement'));
    await tester.pumpAndSettle();
    final post = opened.api.calls.singleWhere((c) => c.method == 'POST');
    expect(post.body, containsPair('amount', 35000));
    expect(post.body, containsPair('method', 'transfer'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('nouveau paiement : refus 422, message sous le champ', (
    tester,
  ) async {
    final server = RentApi(
      onWrite: (call) => problem(
        422,
        'validation_failed',
        'Les données sont invalides.',
        fieldErrors: {
          'amount': ['Le montant doit être supérieur à zéro.'],
        },
      ),
    );
    await _open(
      tester,
      RentRoutes.newPayment,
      arguments: const PaymentTarget(leaseId: leaseId),
      server: server,
    );
    await tester.tap(find.textContaining('Solder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer le paiement'));
    await tester.pumpAndSettle();
    expect(find.text('Le montant doit être supérieur à zéro.'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quittances : liste, mention de notification, fiche', (
    tester,
  ) async {
    await _open(tester, MoneyRoutes.receipts);
    expect(find.textContaining('notifié'), findsOneWidget);
    await tester.tap(find.textContaining('QT-2026-0001').first);
    await tester.pumpAndSettle();
    expect(find.text('Aperçu et partage du PDF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'bail : solde, génération et remboursement visibles selon les rôles',
    (tester) async {
      final server = RentApi()..balanceBody = balanceJson(advance: 5000);
      await _open(
        tester,
        RentRoutes.lease,
        arguments: const ResourceArgs(leaseId),
        server: server,
      );
      expect(find.text('Générer les échéances'), findsOneWidget);
      expect(find.text('Rembourser l’avance'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('bail : rôle sans droit de remboursement, bouton absent', (
    tester,
  ) async {
    final server = RentApi()
      ..balanceBody = balanceJson(advance: 5000)
      ..rolesBody = rolesJson(refunds: 'none');
    await _open(
      tester,
      RentRoutes.lease,
      arguments: const ResourceArgs(leaseId),
      server: server,
    );
    expect(find.text('Rembourser l’avance'), findsNothing);
  });
}
