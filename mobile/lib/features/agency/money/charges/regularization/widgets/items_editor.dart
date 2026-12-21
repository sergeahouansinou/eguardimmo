import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../common/models/charges_choices.dart';
import '../../common/viewmodels/charges_choices_viewmodel.dart';
import '../models/exercise.dart';
import '../models/exercise_input.dart';
import '../models/items_editor_data.dart';
import '../screens/item_form_screen.dart';
import '../services/exercises_service.dart';
import '../services/keys_service.dart';
import '../viewmodels/items_editor_viewmodel.dart';
import 'regularization_text.dart';

/// Édition des postes d'un exercice modifiable : la liste se compose ici,
/// puis part d'un seul envoi (PATCH avec le verrou de version).
class const ItemsEditor({
  super.key,
  required final ExerciseDetail detail,
  required final ChargesChoices choices,
  required final String organization,
  required final VoidCallback onSaved,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => ItemsEditorViewModel(
      c.read<ExercisesService>(),
      c.read<KeysService>(),
      c.read<ChargesChoicesViewModel>().unitsOf,
      organization,
      choices.currency,
      detail,
    )..load(),
    child: _Body(choices: choices, onSaved: onSaved, onCancel: onCancel),
  );
}

class const _Body({
  required final ChargesChoices choices,
  required final VoidCallback onSaved,
  required final VoidCallback onCancel,
}) extends StatefulWidget {
  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState() extends State<_Body> {
  String? _error;

  Future<void> _edit(
    ItemsEditorViewModel viewModel,
    ItemsEditorData data, {
    int? index,
  }) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          data: data,
          currency: widget.choices.currency,
          rubrics: widget.choices.rubrics,
          initial: index == null ? null : viewModel.drafts[index],
        ),
      ),
    );
    switch (result) {
      case final ItemDraft draft:
        viewModel.put(draft, index: index);
      case ItemFormDelete() when index != null:
        viewModel.remove(index);
      default:
        break;
    }
  }

  Future<void> _save(ItemsEditorViewModel viewModel) async {
    setState(() => _error = null);
    final result = await viewModel.save();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Postes enregistrés.')));
        widget.onSaved();
      case WriteRefused():
        setState(() => _error = RegularizationText.refusal(result));
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ItemsEditorViewModel>();
    final choices = widget.choices;
    return AsyncBody<ItemsEditorData>(
      state: viewModel.state,
      onRetry: viewModel.load,
      builder: (context, data) => ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          if (_error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          if (viewModel.drafts.isEmpty)
            Text(
              'Aucun poste pour le moment.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            RuledGroup(
              children: [
                for (final (index, draft) in viewModel.drafts.indexed)
                  RegisterRow(
                    title: draft.label,
                    subtitle: RegularizationText.joined([
                      choices.rubricLabel(draft.rubric),
                      draft.keyId != null
                          ? 'Clé : ${data.keyOf(draft.keyId)?.label ?? '—'}'
                          : 'Lot ${data.units.where((u) => u.id == draft.unitId).firstOrNull?.reference ?? '—'}',
                    ]),
                    note:
                        '${draft.sources.length} source${draft.sources.length > 1 ? 's' : ''}',
                    onTap: () => _edit(viewModel, data, index: index),
                  ),
              ],
            ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton(
                label: 'Ajouter un poste',
                style: AppButtonStyle.outline,
                onPressed: () => _edit(viewModel, data),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Enregistrer les postes',
            expanded: true,
            loading: viewModel.busy,
            onPressed: viewModel.busy ? null : () => _save(viewModel),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Annuler',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: viewModel.busy ? null : widget.onCancel,
          ),
        ],
      ),
    );
  }
}
