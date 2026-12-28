import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/money/accounting/accounting_route_names.dart';
import 'package:eguardimmo/features/agency/money/accounting/accounting_routes.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/accounting_labels.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:eguardimmo/features/agency/services/agency_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'accounting_fixtures.dart';

Future<FakeApiClient> _open(
  WidgetTester tester,
  String route, {
  Object? arguments,
  AccountingApi? server,
  Size size = const Size(320, 900),
  double textScale = 1,
}) async {
  final api = FakeApiClient((server ?? AccountingApi()).call);
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Route<Object?> generate(RouteSettings settings) => MaterialPageRoute<Object?>(
    settings: settings,
    builder: (_) =>
        accountingPageWith(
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
        Provider<AgencyService>.value(value: AgencyService(api)),
        Provider<AppClock>.value(
          value: AppClock(read: () => DateTime(2026, 12, 21)),
        ),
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
  return api;
}

void main() {
  testWidgets('grand livre : relevé des locataires à 320 px', (tester) async {
    await _open(tester, MoneyRoutes.ledger);
    expect(tester.takeException(), isNull);
    expect(find.text('Grand livre'), findsOneWidget);
    expect(find.text('Tous les locataires'), findsOneWidget);
    expect(find.text('4 écritures'), findsOneWidget);
    expect(
      find.textContaining('Paiement virement', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('grand livre : compte demandé par l’adresse', (tester) async {
    final api = await _open(
      tester,
      MoneyRoutes.ledger,
      arguments: const LedgerArgs(account: bankId, currency: 'EUR'),
    );
    expect(tester.takeException(), isNull);
    expect(
      api.calls.firstWhere((c) => c.path == '$base/ledger').query?['account'],
      bankId,
    );
    expect(find.text('Tous les tiers'), findsOneWidget);
  });

  testWidgets('grand livre : texte agrandi sans débordement', (tester) async {
    await _open(tester, MoneyRoutes.ledger, textScale: 1.6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grand livre : 403 expliqué en clair', (tester) async {
    await _open(
      tester,
      MoneyRoutes.ledger,
      server: AccountingApi()
        ..failure = problem(403, 'role_forbidden', 'Interdit'),
    );
    expect(find.textContaining('Votre rôle ne donne pas accès'), findsWidgets);
  });

  testWidgets('grand livre : aucune écriture, message vide', (tester) async {
    await _open(
      tester,
      MoneyRoutes.ledger,
      server: AccountingApi()..noAccounts = true,
    );
    expect(find.textContaining('Aucune écriture comptable'), findsOneWidget);
  });

  testWidgets('grand livre : arguments invalides refusés', (tester) async {
    await _open(
      tester,
      MoneyRoutes.ledger,
      arguments: const LedgerArgs(account: 'pas-un-uuid'),
    );
    expect(find.text('Grand livre'), findsNothing);
  });

  testWidgets('balance : comptes, soldes et totaux à 320 px', (tester) async {
    await _open(tester, MoneyRoutes.trialBalance);
    expect(tester.takeException(), isNull);
    expect(find.text('411000 · Locataires'), findsOneWidget);
    expect(find.text('512000 · Banque'), findsOneWidget);
    expect(find.text('Total débit'), findsOneWidget);
  });

  testWidgets('écritures : journal et ouverture de la fiche', (tester) async {
    await _open(tester, MoneyRoutes.entries);
    expect(tester.takeException(), isNull);
    expect(find.text('Loyer décembre 2026'), findsOneWidget);
    await tester.tap(find.text('Loyer décembre 2026'));
    await tester.pumpAndSettle();
    expect(find.text('Lignes de l’écriture'), findsOneWidget);
    expect(find.textContaining('411000'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fiche d’écriture : lignes et contre-passation', (tester) async {
    await _open(
      tester,
      AccountingRoutes.entry,
      arguments: const ResourceArgs(reversalId),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Voir l’écriture d’origine'), findsOneWidget);
    expect(find.text('Débit'), findsWidgets);
  });

  testWidgets('lignes : lettrage proposé au rôle autorisé', (tester) async {
    final api = await _open(
      tester,
      AccountingRoutes.lines,
      arguments: const LinesArgs(currency: 'EUR'),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Lettrer des lignes'), findsOneWidget);
    await tester.tap(find.text('Lettrer des lignes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lettrer (0)'), findsOneWidget);
    expect(api.calls.where((c) => c.method == 'POST'), isEmpty);
  });

  testWidgets('lignes : sans droit d’écriture, pas de lettrage', (
    tester,
  ) async {
    await _open(
      tester,
      AccountingRoutes.lines,
      arguments: const LinesArgs(currency: 'EUR'),
      server: AccountingApi()..matchingLevel = 'read',
    );
    expect(find.text('Lettrer des lignes'), findsNothing);
  });

  testWidgets('lignes : journaux choisis dans un sélecteur', (tester) async {
    final api = await _open(
      tester,
      AccountingRoutes.lines,
      arguments: const LinesArgs(currency: 'EUR'),
    );
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    expect(find.text('Tous les journaux'), findsOneWidget);
    await tester.tap(find.text('Journaux'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AccountingLabels.journals.values.first));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Appliquer'));
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(
      api.calls
          .where((c) => c.path == '$base/lines')
          .last
          .query?['journals[0]'],
      AccountingLabels.journals.keys.first,
    );
  });

  testWidgets('lignes : devise déduite des soldes sans argument', (
    tester,
  ) async {
    final api = await _open(tester, AccountingRoutes.lines);
    expect(tester.takeException(), isNull);
    expect(
      api.calls.where((c) => c.path == '$base/lines').single.query?['currency'],
      'EUR',
    );
  });

  testWidgets('situation du bail : synthèse et mouvements à 320 px', (
    tester,
  ) async {
    await _open(
      tester,
      AccountingRoutes.leaseStatement,
      arguments: LeaseStatementArgs(
        lease: leaseId,
        currency: 'EUR',
        label: 'Camille Hernandez',
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Camille Hernandez'), findsWidgets);
    expect(find.text('Solde à ce jour'), findsOneWidget);
    expect(find.text('Dépôt de garantie détenu'), findsOneWidget);
  });

  testWidgets('périodes : mois clôturé et mois ouverts', (tester) async {
    await _open(tester, MoneyRoutes.periods);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Clôturée le'), findsOneWidget);
    expect(find.text('Ouverte'), findsWidgets);
  });

  testWidgets('balance : feuille d’export PDF et CSV proposée', (tester) async {
    await _open(tester, MoneyRoutes.trialBalance);
    await tester.tap(find.byTooltip('Exporter la balance'));
    await tester.pumpAndSettle();
    expect(find.text('Voir le PDF'), findsOneWidget);
    expect(find.textContaining('Période trop longue'), findsNothing);
    expect(find.text('Partager en CSV'), findsOneWidget);
  });

  testWidgets('export : le CSV du serveur est remis au partage', (
    tester,
  ) async {
    final api = await _open(tester, MoneyRoutes.trialBalance);
    await tester.tap(find.byTooltip('Exporter la balance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partager en CSV'));
    await tester.pumpAndSettle();
    final sharer =
        tester.element(find.byType(MaterialApp)).read<FileSharer>()
            as FakeFileSharer;
    expect(sharer.shared.single.mimeType, 'text/csv');
    expect(sharer.shared.single.fileName, startsWith('balance-2026-01-01'));
    final download = api.calls.firstWhere((c) => c.method == 'DOWNLOAD');
    expect(download.path, contains('/accounts/export'));
    expect(download.path, contains('format=csv'));
  });
}
