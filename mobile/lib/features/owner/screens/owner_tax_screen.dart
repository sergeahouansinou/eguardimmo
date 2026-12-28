import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../models/tax_statement.dart';
import '../viewmodels/owner_tax_viewmodel.dart';
import '../widgets/paper_empty.dart';
import '../widgets/tax_content.dart';

/// Écran 206 : récapitulatif fiscal des revenus fonciers.
class const OwnerTaxScreen({super.key}) extends StatelessWidget {
  Future<void> _download(
    BuildContext context,
    OwnerTaxViewModel viewModel,
    TaxStatement statement,
    Rect? origin,
  ) async {
    final failure = await viewModel.downloadPdf(statement, origin: origin);
    if (!context.mounted) return;
    if (failure == null) {
      showHomeToast(context, 'Récapitulatif téléchargé en PDF');
    } else {
      showHomeToast(context, failure, warning: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OwnerTaxViewModel>();
    final years = viewModel.years;
    final selected = viewModel.year;
    return SpaceRoot(
      subtitle: 'Espace propriétaire',
      title: 'Fiscalité',
      titleAction: years.isEmpty || selected == null
          ? null
          : StatusSelect<int>(
              label: 'Année de revenus',
              selected: selected,
              onSelected: (year) => unawaited(viewModel.selectYear(year)),
              options: [
                for (final year in years)
                  StatusOption(value: year, label: 'Revenus $year'),
              ],
            ),
      body: AsyncBody<TaxOverview>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, overview) {
          final statement = overview.statement;
          if (statement == null) {
            return RefreshIndicator(
              onRefresh: viewModel.load,
              child: const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: PaperEmpty(
                  title: 'Aucun récapitulatif publié',
                  message: 'L’agence publie le récapitulatif d’une année après sa clôture, en début d’année suivante.',
                ),
              ),
            );
          }
          return TaxContent(
            statement: statement,
            onRefresh: viewModel.load,
            busy: viewModel.isBusy(statement.summary.id),
            onDownload: viewModel.downloading
                ? null
                : (origin) => _download(context, viewModel, statement, origin),
          );
        },
      ),
    );
  }
}
