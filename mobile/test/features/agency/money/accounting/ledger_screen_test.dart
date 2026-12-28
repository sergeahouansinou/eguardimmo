import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/agency/money/accounting/screens/ledger_screen.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/accounting_export_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/accounting_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/ledger_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/accounting/widgets/ledger_filter_button.dart';
import 'package:eguardimmo/features/agency/money/widgets/date_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/wheel.dart';
import 'accounting_fixtures.dart';

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

class _Harness(final FakeApiClient api, final FakeFileSharer sharer) {}

Future<_Harness> _open(
  WidgetTester tester, {
  AccountingApi? server,
  Size size = const Size(375, 1400),
  double textScale = 1,
}) async {
  final backend = server ?? (AccountingApi()..namedTenants = true);
  final api = FakeApiClient(backend.call);
  final sharer = FakeFileSharer();
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<AccountingService>(create: (_) => AccountingService(api)),
        Provider<AccountingExportService>(
          create: (_) => AccountingExportService(api),
        ),
        Provider<FileSharer>.value(value: sharer),
        Provider<MediaCache>.value(value: MemoryMediaCache()),
        ChangeNotifierProvider(
          create: (_) => LedgerViewModel(
            AccountingService(api),
            agencyOrgId,
            clock: () => DateTime(2026, 12, 21),
          )..load(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const LedgerScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Harness(api, sharer);
}

Finder _rich(String text) => find.textContaining(text, findRichText: true);

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(_rich(text).first).dy;

LedgerViewModel _viewModel(WidgetTester tester) =>
    tester.element(find.byType(LedgerScreen)).read<LedgerViewModel>();

void _mockClipboard(WidgetTester tester, List<String> copied) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add(
          (call.arguments as Map<Object?, Object?>)['text']! as String,
        );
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
}

void main() {
  testWidgets('relevé : sélecteurs, totaux, compteur et écritures', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Grand livre'), findsOneWidget);
    expect(find.text('Tous les locataires'), findsOneWidget);
    expect(find.text('Filtres de période'), findsOneWidget);
    expect(
      find.text('01 janv. – 21 déc. 2026 · Frais de recouvrement'),
      findsOneWidget,
    );
    expect(find.text('Solde de la période'), findsOneWidget);
    expect(find.text(_eur(89500)), findsOneWidget);
    expect(find.text(_eur(124500)), findsOneWidget);
    expect(find.text(_eur(35000)), findsOneWidget);
    expect(find.text('4 écritures'), findsOneWidget);
    expect(find.text('Plus récentes'), findsOneWidget);
    expect(find.text('Frais'), findsOneWidget);
    expect(find.text('Appel'), findsNWidgets(2));
    expect(find.text('Paiement'), findsOneWidget);
    expect(find.text('Recouvrement'), findsOneWidget);
    expect(find.text('Banque'), findsOneWidget);
    expect(_rich('Julien Martin · Loyer décembre 2026'), findsOneWidget);
    expect(find.text('10 déc. 2026 · 2026-000004'), findsOneWidget);
    expect(find.text('D : ${_eur(4500)}'), findsOneWidget);
    expect(find.text('C : ${_eur(35000)}'), findsOneWidget);
    expect(find.text('S : ${_eur(39500)}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('relevé : plus récentes d’abord puis tri inversé sans appel', (
    tester,
  ) async {
    final harness = await _open(tester);
    expect(
      _top(tester, 'Frais de recouvrement, dossier'),
      lessThan(_top(tester, 'Paiement virement')),
    );
    final calls = harness.api.calls.length;
    await tester.tap(find.text('Plus récentes'));
    await tester.pumpAndSettle();
    expect(find.text('Plus anciennes'), findsOneWidget);
    expect(
      _top(tester, 'Paiement virement'),
      lessThan(_top(tester, 'Frais de recouvrement, dossier')),
    );
    expect(harness.api.calls.length, calls);
  });

  testWidgets('locataire : choix d’un locataire rechargé côté serveur', (
    tester,
  ) async {
    final harness = await _open(tester);
    await tester.tap(find.byType(LedgerFilterButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Locataire'), findsOneWidget);
    expect(find.text('Toute l’agence'), findsOneWidget);
    expect(find.text('Julien Martin'), findsWidgets);
    expect(find.text('${_eur(50000)} · 1 ligne'), findsOneWidget);
    expect(find.text('${_eur(39500)} · 3 lignes'), findsOneWidget);
    await tester.tap(find.text('Camille Hernandez').last);
    await tester.pumpAndSettle();
    final ledgerCall = harness.api.calls.lastWhere(
      (c) => c.path == '$base/ledger',
    );
    expect(ledgerCall.query?['party'], partyId);
    expect(find.text('3 écritures'), findsOneWidget);
    expect(find.text('Camille Hernandez'), findsWidgets);
    expect(_rich('Julien Martin'), findsNothing);
  });

  testWidgets('locataire : recherche faite par le serveur, aucun résultat', (
    tester,
  ) async {
    final harness = await _open(tester);
    await tester.tap(find.byType(LedgerFilterButton).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'inconnu');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls
          .where((c) => c.path == '$base/accounts/$receivableId/parties')
          .last
          .query?['q'],
      'inconnu',
    );
    expect(find.text('Aucun locataire trouvé'), findsOneWidget);
  });

  testWidgets('locataire : « Tous les locataires » remet tout le monde', (
    tester,
  ) async {
    await _open(tester);
    await _viewModel(tester).selectParty(null);
    await tester.tap(find.byType(LedgerFilterButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tous les locataires').last);
    await tester.pumpAndSettle();
    expect(find.text('4 écritures'), findsOneWidget);
  });

  testWidgets(
    'filtres : frais décochés sans nouvel appel, puis réinitialisés',
    (tester) async {
      final harness = await _open(tester);
      final calls = harness.api.calls.length;
      await tester.tap(find.text('Filtres de période'));
      await tester.pumpAndSettle();
      expect(find.text('Du'), findsOneWidget);
      expect(find.text('Au'), findsOneWidget);
      expect(find.text('Inclure les frais de recouvrement'), findsOneWidget);
      expect(find.text('Inclure les charges (dépenses)'), findsOneWidget);
      await tester.tap(find.text('Inclure les frais de recouvrement'));
      await tester.pump();
      await tester.tap(find.text('Générer le grand livre'));
      await tester.pumpAndSettle();
      expect(find.text('3 écritures'), findsOneWidget);
      expect(find.text('Frais'), findsNothing);
      expect(find.text('01 janv. – 21 déc. 2026'), findsOneWidget);
      expect(find.text(_eur(120000)), findsOneWidget);
      expect(harness.api.calls.length, calls);
      await tester.tap(find.text('Filtres de période'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
      await tester.tap(find.text('Réinitialiser'));
      await tester.pump();
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
      expect(tester.widget<Switch>(find.byType(Switch).last).value, isFalse);
    },
  );

  testWidgets(
    'filtres : les charges ne sont pas proposées pour un seul tiers',
    (tester) async {
      await _open(tester);
      await tester.tap(find.byType(LedgerFilterButton).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Julien Martin').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filtres de période'));
      await tester.pumpAndSettle();
      expect(find.text('Inclure les frais de recouvrement'), findsOneWidget);
      expect(find.text('Inclure les charges (dépenses)'), findsNothing);
    },
  );

  testWidgets('filtres : les charges ajoutent le relevé des dépenses', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      server: AccountingApi()
        ..namedTenants = true
        ..withExpenses = true,
    );
    await tester.tap(find.text('Filtres de période'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inclure les charges (dépenses)'));
    await tester.pump();
    await tester.tap(find.text('Générer le grand livre'));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls
          .where((c) => c.path == '$base/ledger')
          .last
          .query?['account'],
      expensesId,
    );
    expect(find.text('5 écritures'), findsOneWidget);
    expect(find.text('Charge'), findsOneWidget);
    expect(_rich('Charges générales · Plomberie Lecoq'), findsOneWidget);
    expect(
      find.text('01 janv. – 21 déc. 2026 · Frais de recouvrement · Charges'),
      findsOneWidget,
    );
  });

  testWidgets('filtres : une nouvelle période est envoyée au serveur', (
    tester,
  ) async {
    final harness = await _open(tester);
    await tester.tap(find.text('Filtres de période'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DateField).first);
    await tester.pumpAndSettle();
    final shown = wheelDate(tester);
    await pickOnWheel(tester, DateTime(shown.year, shown.month, 28));
    await tester.tap(find.text('Générer le grand livre'));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls
          .where((c) => c.path == '$base/ledger')
          .last
          .query?['from'],
      '2026-01-28',
    );
    expect(
      find.text('28 janv. – 21 déc. 2026 · Frais de recouvrement'),
      findsOneWidget,
    );
  });

  testWidgets('filtres : une période inversée est refusée', (tester) async {
    final harness = await _open(tester);
    final calls = harness.api.calls.length;
    await tester.tap(find.text('Filtres de période'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DateField).first);
    await tester.pumpAndSettle();
    final shown = wheelDate(tester);
    await pickOnWheel(tester, DateTime(shown.year, shown.month + 11, 28));
    expect(
      find.text('La date de début doit précéder la date de fin.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Générer le grand livre'));
    await tester.pumpAndSettle();
    expect(find.text('Générer le grand livre'), findsOneWidget);
    expect(harness.api.calls.length, calls);
  });

  testWidgets(
    'détail d’une écriture : tous les champs et copie de la référence',
    (tester) async {
      await _open(tester);
      final copied = <String>[];
      _mockClipboard(tester, copied);
      await tester.tap(_rich('Frais de recouvrement, dossier').first);
      await tester.pumpAndSettle();
      expect(find.text('Détail de l’écriture'), findsOneWidget);
      for (final text in [
        'Locataire',
        'Libellé',
        'Date',
        'Référence',
        'Journal',
        'Origine',
        'Compte',
        'Débit',
        'Solde',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(
        find.text('Frais de recouvrement, dossier RC-2026-0007'),
        findsOneWidget,
      );
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('10 déc. 2026'), findsOneWidget);
      expect(find.text('2026-000004'), findsOneWidget);
      expect(find.text('411000 · Locataires'), findsOneWidget);
      await tester.tap(find.byTooltip('Copier la référence'));
      await tester.pumpAndSettle();
      expect(copied, ['2026-000004']);
      expect(find.text('Détail de l’écriture'), findsNothing);
      expect(find.text('Référence copiée'), findsOneWidget);
    },
  );

  testWidgets('détail d’un paiement : crédit et solde positif', (tester) async {
    await _open(tester);
    await tester.tap(_rich('Paiement virement').first);
    await tester.pumpAndSettle();
    expect(find.text('Crédit'), findsOneWidget);
    expect(find.text('Débit'), findsNothing);
    expect(find.text('Paiement'), findsWidgets);
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Détail de l’écriture'), findsNothing);
  });

  testWidgets('aide : journaux, types d’écriture et lecture du solde', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.byTooltip('Comprendre les codes'));
    await tester.pumpAndSettle();
    expect(find.text('Comprendre le grand livre'), findsOneWidget);
    expect(find.text('Journal comptable'), findsOneWidget);
    expect(find.text('Dépôts de garantie'), findsOneWidget);
    expect(find.text('Dépenses et factures fournisseurs'), findsOneWidget);
    expect(find.text('Type d’écriture'), findsOneWidget);
    expect(find.text('Débit, crédit et solde'), findsOneWidget);
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Comprendre le grand livre'), findsNothing);
  });

  testWidgets('export : le CSV du serveur est remis au partage', (
    tester,
  ) async {
    final harness = await _open(tester);
    await tester.tap(find.byTooltip('Exporter'));
    await tester.pumpAndSettle();
    expect(find.text('Exporter le grand livre'), findsOneWidget);
    expect(
      find.text(
        '01 janv. – 21 déc. 2026 · Frais de recouvrement · Tous les locataires',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Toutes les écritures, ouvrable dans un tableur.'),
      findsOneWidget,
    );
    expect(
      find.text('Limité à 2 ans : réduisez la période ou exportez en CSV.'),
      findsOneWidget,
    );
    await tester.tap(find.text('CSV (universel)'));
    await tester.pumpAndSettle();
    final download = harness.api.calls.firstWhere(
      (c) => c.method == 'DOWNLOAD',
    );
    expect(download.path, contains('/ledger/export'));
    expect(download.path, contains('format=csv'));
    expect(download.path, contains('account=$receivableId'));
    expect(download.path, contains('from=2026-01-01'));
    expect(download.path, contains('to=2026-12-21'));
    expect(download.path, isNot(contains('party=')));
    expect(harness.sharer.shared.single.mimeType, 'text/csv');
    expect(
      harness.sharer.shared.single.fileName,
      'grand-livre-2026-01-01-2026-12-21.csv',
    );
    expect(find.text('Exporter le grand livre'), findsNothing);
    expect(
      find.text('Export CSV prêt · grand-livre-2026-01-01-2026-12-21.csv'),
      findsOneWidget,
    );
  });

  testWidgets('export : le locataire choisi est transmis', (tester) async {
    final harness = await _open(tester);
    await tester.tap(find.byType(LedgerFilterButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camille Hernandez').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Exporter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Camille Hernandez'), findsWidgets);
    await tester.tap(find.text('CSV (universel)'));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls.firstWhere((c) => c.method == 'DOWNLOAD').path,
      contains('party=$partyId'),
    );
  });

  testWidgets('export : PDF refusé au-delà de deux ans', (tester) async {
    final harness = await _open(tester);
    await _viewModel(tester)
        .apply(_viewModel(tester).options.copyWith(from: DateTime(2024)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Exporter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Exporter le grand livre'), findsOneWidget);
    expect(harness.api.calls.where((c) => c.method == 'DOWNLOAD'), isEmpty);
  });

  testWidgets('export : échec du serveur affiché dans la feuille', (
    tester,
  ) async {
    await _open(
      tester,
      server: AccountingApi()
        ..namedTenants = true
        ..downloadFailure = problem(422, 'export_too_large', 'Trop de lignes'),
    );
    await tester.tap(find.byTooltip('Exporter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CSV (universel)'));
    await tester.pumpAndSettle();
    expect(find.text('Exporter le grand livre'), findsOneWidget);
    expect(find.textContaining('Trop de lignes'), findsOneWidget);
  });

  testWidgets('relevé vide : message centré et totaux à zéro', (tester) async {
    await _open(
      tester,
      server: AccountingApi()
        ..namedTenants = true
        ..emptyLedger = true,
    );
    expect(find.text('Aucune écriture sur cette période'), findsOneWidget);
    expect(
      find.text('Choisissez un autre locataire ou élargissez la période.'),
      findsOneWidget,
    );
    expect(find.text('0 écriture'), findsOneWidget);
    expect(find.text(_eur(0)), findsNWidgets(3));
  });

  testWidgets('aucun compte comptable : message d’état', (tester) async {
    await _open(tester, server: AccountingApi()..noAccounts = true);
    expect(find.textContaining('Aucune écriture comptable'), findsOneWidget);
    expect(find.text('Tous les locataires'), findsNothing);
  });

  testWidgets('403 expliqué en clair, reprise possible', (tester) async {
    final server = AccountingApi()
      ..namedTenants = true
      ..failure = problem(403, 'role_forbidden', 'Interdit');
    await _open(tester, server: server);
    expect(find.textContaining('Votre rôle ne donne pas accès'), findsWidgets);
    server.failure = null;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('4 écritures'), findsOneWidget);
  });

  testWidgets('panne réseau : message d’erreur, jamais un relevé vide', (
    tester,
  ) async {
    await _open(tester, server: AccountingApi()..failure = networkFailure());
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Aucune écriture sur cette période'), findsNothing);
  });

  testWidgets(
    '320 px et texte à 200 % : aucun débordement, feuilles comprises',
    (tester) async {
      await _open(tester, size: const Size(320, 900), textScale: 2);
      expect(tester.takeException(), isNull);
      for (final open in [
        () => tester.tap(find.byTooltip('Comprendre les codes')),
        () => tester.tap(find.byTooltip('Exporter')),
        () => tester.tap(find.text('Filtres de période')),
        () => tester.tap(find.byType(LedgerFilterButton).first),
      ]) {
        await open();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        _rich('Paiement virement'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(_rich('Paiement virement'));
      await tester.pumpAndSettle();
      await tester.tap(_rich('Paiement virement'));
      await tester.pumpAndSettle();
      expect(find.text('Détail de l’écriture'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
