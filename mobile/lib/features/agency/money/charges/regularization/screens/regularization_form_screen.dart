import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../money_route_names.dart';
import '../../charges_route_names.dart';
import '../../common/widgets/charges_org_page.dart';
import '../viewmodels/regularization_form_viewmodel.dart';
import '../widgets/form/lease_step.dart';
import '../widgets/form/period_step.dart';
import '../widgets/form/preview_card.dart';
import '../widgets/form/tenant_step.dart';
import '../widgets/regularization_text.dart';
import '../widgets/shared/regularization_icons.dart';

/// Nouvelle régularisation : locataire, bail, période, aperçu, émission.
class const RegularizationFormScreen({super.key}) extends StatefulWidget {
  @override
  State<RegularizationFormScreen> createState() =>
      _RegularizationFormScreenState();
}

class _RegularizationFormScreenState() extends State<RegularizationFormScreen> {
  static const _debounce = Duration(milliseconds: 350);

  final _search = TextEditingController();
  Timer? _timer;
  bool _tried = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _typed(RegularizationFormViewModel viewModel, String text) {
    _timer?.cancel();
    _timer = Timer(_debounce, () => viewModel.search(text));
  }

  Future<void> _calculate(RegularizationFormViewModel viewModel) async {
    setState(() {
      _tried = true;
      _error = null;
    });
    if (!viewModel.valid) return;
    final result = await viewModel.calculate();
    if (!mounted) return;
    if (result is WriteRefused) {
      setState(() => _error = RegularizationText.refusal(result));
    }
  }

  Future<void> _editItems(
    RegularizationFormViewModel viewModel,
    String exerciseId,
  ) async {
    await Navigator.pushNamed<Object?>(
      context,
      ChargesRoutes.exercise,
      arguments: ResourceArgs(exerciseId, tab: 1),
    );
    if (mounted) await _calculate(viewModel);
  }

  Future<void> _finalize(RegularizationFormViewModel viewModel) async {
    final count = viewModel.issuedCount;
    final confirmed = await confirmAction(
      context,
      title: 'Finaliser la régularisation ?',
      message:
          'L’exercice du bien est émis : $count décompte${count > 1 ? 's' : ''} sont numérotés, figés et notifiés aux locataires concernés. Cette opération ne s’annule pas.',
      confirmLabel: 'Finaliser',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await viewModel.finalize();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Régularisation créée')));
        final id = viewModel.issuedStatementId;
        if (id == null) {
          Navigator.pop(context);
        } else {
          await Navigator.pushReplacementNamed<Object?, Object?>(
            context,
            ChargesRoutes.statement,
            arguments: ResourceArgs(id),
          );
        }
      case WriteRefused():
        setState(() => _error = RegularizationText.refusal(result));
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RegularizationFormViewModel>();
    final preview = viewModel.preview;
    return SubPageScaffold(
      title: 'Nouvelle régularisation',
      fallbackRoute: MoneyRoutes.exercises,
      footer: preview?.statement == null || !context.chargesPermissions.issue
          ? null
          : AppButton(
              label: 'Finaliser la régularisation',
              expanded: true,
              loading: viewModel.busy,
              onPressed: viewModel.busy ? null : () => _finalize(viewModel),
            ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          if (_error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          TenantStep(
            viewModel: viewModel,
            controller: _search,
            onSearch: (text) => _typed(viewModel, text),
          ),
          LeaseStep(viewModel: viewModel, showErrors: _tried),
          PeriodStep(viewModel: viewModel, showErrors: _tried),
          const SizedBox(height: AppSpacing.md),
          TextButton.icon(
            icon: viewModel.busy && preview == null
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(RegIcons.document, size: 18),
            label: const Text('Calculer l’aperçu'),
            onPressed: viewModel.busy ? null : () => _calculate(viewModel),
          ),
          if (preview != null)
            PreviewCard(
              preview: preview,
              onEditItems: () => _editItems(viewModel, preview.exerciseId),
            ),
        ],
      ),
    );
  }
}
