import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../models/mandant_statement.dart';
import '../services/mandates_reporting_service.dart';
import '../viewmodels/mandants_viewmodels.dart';

/// Relevé du compte du mandant, de janvier à aujourd'hui, tel que le serveur
/// le calcule.
Future<void> showMandantStatement(
  BuildContext context, {
  required String organization,
  required String mandantId,
}) {
  final now = context.read<AppClock>().now();
  final viewModel = MandantStatementViewModel(
    context.read<MandatesReportingService>(),
    organization,
    mandantId,
    from: DateTime(now.year),
    to: DateTime(now.year, now.month, now.day),
  );
  viewModel.load();
  return showAppSheet<void>(
    context,
    builder: (_) => _StatementSheet(viewModel: viewModel),
  ).whenComplete(viewModel.dispose);
}

class const _StatementSheet({
  required final MandantStatementViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Relevé du compte mandant',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 420,
          child: AsyncBody<MandantStatement>(
            state: viewModel.state,
            onRetry: viewModel.load,
            builder: (context, statement) => ListView(
              children: [
                KeyValueRow(
                  label: 'Période',
                  value: Formatters.dateRange(statement.from, statement.to),
                ),
                KeyValueRow(
                  label: 'Solde d’ouverture',
                  value: statement.opening.text,
                ),
                for (final line in statement.lines)
                  RegisterRow(
                    title: line.label,
                    amount: line.credit.isZero
                        ? '− ${line.debit.text}'
                        : '+ ${line.credit.text}',
                    subtitle:
                        '${Formatters.dateLong(line.date)} · solde ${line.balance.text}',
                    note: line.isReversal ? 'Extourne' : null,
                  ),
                KeyValueRow(
                  label: 'Solde de clôture',
                  value: statement.closing.text,
                  emphasized: true,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
