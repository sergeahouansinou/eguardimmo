import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../accounting_route_names.dart';
import '../display/accounting_display_specs.dart';
import '../models/journal_line.dart';
import '../models/line_filters.dart';
import '../services/accounting_service.dart';
import '../services/ledger_matching_service.dart';
import '../viewmodels/accounting_loader.dart';
import '../viewmodels/currencies_viewmodel.dart';
import '../viewmodels/lines_viewmodel.dart';
import 'lines_screen.dart';

/// Lignes de journal : la devise vient de l'adresse ou, à défaut, des soldes
/// du serveur ; l'écran ne s'affiche qu'une fois la devise connue.
class const LinesHost({super.key, required final LinesArgs args})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final fixed = args.currency;
    if (fixed != null) return _Lines(args: args, currency: fixed);
    final currencies = context.watch<CurrenciesViewModel>();
    final chosen = currencies.state.dataOrNull == null
        ? null
        : currencyChoice(currencies.state.dataOrNull!, null);
    if (chosen != null) return _Lines(args: args, currency: chosen);
    return SubPageScaffold(
      title: 'Lignes de journal',
      fallbackRoute: MoneyRoutes.entries,
      body: AsyncBody<List<String>>(
        state: currencies.state,
        onRetry: currencies.load,
        isEmpty: (list) => list.isEmpty,
        emptyMessage: 'Aucune écriture comptable pour le moment.',
        builder: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class const _Lines({
  required final LinesArgs args,
  required final String currency,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final organization = context.read<CurrenciesViewModel>().organization;
    return MultiProvider(
      key: ValueKey('$organization|$currency'),
      providers: [
        ChangeNotifierProvider(
          create: (c) => LinesViewModel(
            c.read<AccountingService>(),
            c.read<LedgerMatchingService>(),
            organization,
            currency,
            initial: LineFilters(currency: currency, accountId: args.account),
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<JournalLine>(linesDisplay)..load(),
        ),
      ],
      child: const LinesScreen(),
    );
  }
}
