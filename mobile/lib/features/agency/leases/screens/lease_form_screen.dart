import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/agency_access.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/lease_access.dart';
import '../viewmodels/lease_form_viewmodel.dart';
import '../widgets/form/lease_step_conditions.dart';
import '../widgets/form/lease_step_indicator.dart';
import '../widgets/form/lease_step_terms.dart';
import '../widgets/form/lease_step_units.dart';

class const LeaseFormScreen({super.key}) extends StatelessWidget {
  Future<void> _submit(BuildContext context) async {
    final viewModel = context.read<LeaseFormViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await viewModel.submit();
    if (result is! WriteDone) return;
    messenger.showSnackBar(const SnackBar(content: Text('Bail enregistré.')));
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseFormViewModel>();
    final AgencyAccess? access = context
        .watch<AgencyAccessViewModel>()
        .state
        .dataOrNull;
    final loaded = viewModel.state.dataOrNull;
    final draft = viewModel.draft;
    final light = draft.signed;
    final step = viewModel.step;
    return PopScope(
      canPop: step == 0 || light,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.back();
      },
      child: SubPageScaffold(
        title: 'Modifier le bail',
        fallbackRoute: RouteName.agencyLeasesHome,
        bottom: loaded == null || light
            ? null
            : LeaseStepIndicator(
                step: step,
                titles: LeaseFormViewModel.stepTitles,
              ),
        footer:
            loaded == null || (access != null && !LeaseAccess.canWrite(access))
            ? null
            : ActionRow(
                children: [
                  if (step > 0 && !light)
                    TextButton(
                      onPressed: viewModel.busy ? null : viewModel.back,
                      child: const Text('Retour'),
                    ),
                  AppButton(
                    label: viewModel.isLastStep ? 'Enregistrer' : 'Continuer',
                    loading: viewModel.busy,
                    onPressed: viewModel.isLastStep
                        ? (viewModel.canContinue
                              ? () => _submit(context)
                              : null)
                        : (viewModel.canContinue ? viewModel.next : null),
                  ),
                ],
              ),
        body: AsyncBody<LeaseFormContext>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, lists) => GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                if (access != null && !LeaseAccess.canWrite(access))
                  const InlineMessage(
                    message: 'Lecture seule : votre rôle ne permet pas de modifier les baux.',
                  )
                else if (viewModel.isEdit && light)
                  LeaseLightForm(viewModel: viewModel, lists: lists)
                else
                  switch (step) {
                    0 => LeaseStepUnits(viewModel: viewModel),
                    1 => LeaseStepTerms(
                      viewModel: viewModel,
                      components: lists.components,
                    ),
                    _ => LeaseStepConditions(
                      viewModel: viewModel,
                      lists: lists,
                    ),
                  },
                if (viewModel.submitError case final message?
                    when viewModel.errors.isEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  InlineMessage(message: message),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
