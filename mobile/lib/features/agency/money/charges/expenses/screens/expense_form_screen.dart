import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/reauth/reauth_guard.dart';
import '../../../../../../core/services/app_clock.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/state/load_state.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/action_row.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/skeleton.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../money_route_names.dart';
import '../../../viewmodels/money_access_viewmodel.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_permissions.dart';
import '../../common/viewmodels/charges_choices_viewmodel.dart';
import '../../common/widgets/charges_org_page.dart';
import '../viewmodels/expense_form_controller.dart';
import '../viewmodels/new_expense_viewmodel.dart';
import '../widgets/expense_buttons.dart';
import '../widgets/expense_icons.dart';
import '../widgets/expense_text.dart';
import '../widgets/form/amounts_card.dart';
import '../widgets/form/dates_card.dart';
import '../widgets/form/identity_card.dart';
import '../widgets/form/settlement_card.dart';
import '../widgets/proof_picker.dart';
import '../widgets/quick_fill_bar.dart';

/// Nouvelle dépense : tant que les biens, les types et les droits ne sont
/// pas lus, aucun champ n'est proposé.
class const ExpenseFormScreen({super.key}) extends StatelessWidget {
  static const title = 'Nouvelle dépense';

  @override
  Widget build(BuildContext context) {
    final choicesViewModel = context.watch<ChargesChoicesViewModel>();
    final access = context.watch<MoneyAccessViewModel>().state;
    final choices = choicesViewModel.state.dataOrNull;
    if (choices == null || access is Idle || access is Loading) {
      return SubPageScaffold(
        title: title,
        fallbackRoute: MoneyRoutes.expenses,
        body: AsyncBody<ChargesChoices>(
          state: choices == null
              ? choicesViewModel.state
              : const Loading<ChargesChoices>(),
          onRetry: choicesViewModel.load,
          skeleton: SkeletonKind.detail,
          builder: (context, _) => const Skeleton(kind: SkeletonKind.detail),
        ),
      );
    }
    return _ExpenseForm(
      key: ValueKey(context.chargesPermissions.thirdParty),
      choices: choices,
    );
  }
}

class const _ExpenseForm({super.key, required final ChargesChoices choices})
    extends StatefulWidget {
  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState() extends State<_ExpenseForm> {
  late final ExpenseFormController _form;

  @override
  void initState() {
    super.initState();
    final clock = context.read<AppClock>().now();
    _form = ExpenseFormController(
      widget.choices,
      DateTime(clock.year, clock.month, clock.day),
      context.read<ChargesChoicesViewModel>().unitsOf,
      context.read<NewExpenseViewModel>().latest,
      thirdParty: ChargesPermissions.of(
        context.read<MoneyAccessViewModel>().state.dataOrNull,
      ).thirdParty,
    )..useDefaultSettlement();
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _addProof({
    ProofSource? source,
    String? message,
    bool quick = false,
  }) async {
    final chosen = source ?? await askProofSource(context);
    if (chosen == null || !mounted) return;
    final pick = await pickProof(context, chosen);
    if (!mounted) return;
    switch (pick) {
      case ProofPicked(:final document):
        _form.attachProof(document, message: message);
      case ProofRefused(message: final refusal):
        quick ? _form.say(refusal, failed: true) : _form.rejectProof(refusal);
      case null:
        break;
    }
  }

  Future<void> _save(NewExpenseViewModel viewModel) async {
    final input = _form.submit();
    if (input == null) return;
    final result = await viewModel.record(
      input,
      (action) => ReauthGuard.runWrite(context, action),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              viewModel.pendingApproval
                  ? 'Dépense enregistrée, en attente de validation'
                  : 'Dépense enregistrée',
            ),
          ),
        );
        if (Navigator.canPop(context)) {
          Navigator.pop(context, true);
        } else {
          await Navigator.pushReplacementNamed<Object?, Object?>(
            context,
            MoneyRoutes.expenses,
          );
        }
      case WriteRefused():
        _form.refuse(result);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewExpenseViewModel>();
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) {
        final errors = _form.errors;
        final refused = _form.refused;
        final optional = _form.proofRequired ? 1 : 2;
        return SubPageScaffold(
          title: ExpenseFormScreen.title,
          fallbackRoute: MoneyRoutes.expenses,
          footer: ActionRow(
            children: [
              Semantics(
                liveRegion: true,
                child: _Missing(count: _form.missing),
              ),
              ExpensePrimaryButton(
                label: 'Enregistrer la dépense',
                loading: viewModel.busy,
                onPressed: viewModel.busy ? null : () => _save(viewModel),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (refused != null) ...[
                InlineMessage(message: ExpenseText.refusal(refused)),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_form.tried && errors.any && refused == null) ...[
                const InlineMessage(message: 'Corrigez les champs signalés.'),
                const SizedBox(height: AppSpacing.md),
              ],
              QuickFillBar(
                actions: [
                  QuickFillAction(
                    label: 'Photo de facture',
                    icon: ExpenseIcons.camera,
                    onPressed: () => _addProof(
                      source: ProofSource.camera,
                      message: 'Photo jointe comme justificatif.',
                      quick: true,
                    ),
                  ),
                  QuickFillAction(
                    label: 'E-mail reçu',
                    icon: ExpenseIcons.mail,
                    onPressed: () => _addProof(
                      source: ProofSource.file,
                      message: 'Pièce jointe comme justificatif.',
                      quick: true,
                    ),
                  ),
                  QuickFillAction(
                    label: 'Refaire',
                    icon: ExpenseIcons.repeat,
                    onPressed: _form.repeatLatest,
                  ),
                ],
                message: _form.quickMessage,
                failed: _form.quickFailed,
                onUndo: _form.canUndo ? _form.undoQuick : null,
              ),
              const SizedBox(height: AppSpacing.md),
              KindCard(form: _form),
              const SizedBox(height: AppSpacing.md),
              IdentityCard(form: _form, errors: errors),
              const SizedBox(height: AppSpacing.md),
              DatesCard(form: _form, errors: errors),
              const SizedBox(height: AppSpacing.md),
              AmountsCard(form: _form, errors: errors),
              const SizedBox(height: AppSpacing.md),
              SettlementCard(
                form: _form,
                errors: errors,
                onAddProof: _addProof,
              ),
              if (!_form.detailsOpen) ...[
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ExpenseTextAction(
                    label:
                        'Ajouter des détails · $optional '
                        '${optional > 1 ? 'champs facultatifs' : 'champ facultatif'}',
                    icon: ExpenseIcons.more,
                    onPressed: _form.openDetails,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class const _Missing({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final label = count == 0
        ? 'Tous les champs requis sont remplis'
        : count > 1
        ? 'champs requis'
        : 'champ requis';
    return Text.rich(
      TextSpan(
        children: [
          if (count > 0)
            TextSpan(
              text: '$count ',
              style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          TextSpan(text: label, style: theme.labelSmall),
        ],
      ),
    );
  }
}
