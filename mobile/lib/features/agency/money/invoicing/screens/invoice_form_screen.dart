import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../viewmodels/invoice_form_viewmodel.dart';
import '../widgets/draft_form_controller.dart';
import '../widgets/draft_line_card.dart';
import '../widgets/lookup_sheets.dart';
import '../widgets/picker_field.dart';

/// Création ou modification d'un brouillon : le serveur numérote, calcule la
/// TVA et les totaux à l'émission ; ici on saisit seulement destinataire,
/// dates et lignes.
class const InvoiceFormScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<InvoiceFormViewModel>();
    final editing = model.draftId != null;
    return SubPageScaffold(
      title: editing ? 'Modifier le brouillon' : 'Nouvelle facture',
      fallbackRoute: MoneyRoutes.invoices,
      body: AsyncBody<InvoiceFormContext>(
        state: model.state,
        onRetry: model.load,
        builder: (context, data) => _FormBody(
          key: ValueKey(data.draft?.lockVersion ?? 'new'),
          data: data,
        ),
      ),
    );
  }
}

class const _FormBody({super.key, required final InvoiceFormContext data})
    extends StatefulWidget {
  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState() extends State<_FormBody> {
  late final DraftFormController _form = DraftFormController(widget.data);
  String? _error;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _pickRecipient() async {
    final party = await pickParty(context);
    if (party != null) _form.setRecipient(party.id, party.name);
  }

  Future<void> _save() async {
    final input = _form.build();
    if (input == null) {
      return setState(() => _error = 'Corrigez les champs signalés.');
    }
    setState(() => _error = null);
    final model = context.read<InvoiceFormViewModel>();
    final result = await model.save(input);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(model.saved?.id);
      case WriteRefused(:final message, :final fieldErrors):
        _form.showServerErrors(fieldErrors);
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<InvoiceFormViewModel>();
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                if (_error case final message?) ...[
                  InlineMessage(message: message),
                  const SizedBox(height: AppSpacing.md),
                ],
                const SectionLabel(title: 'Destinataire'),
                PickerField(
                  label: 'Facturer à',
                  placeholder: 'Choisir un locataire, propriétaire ou tiers',
                  value: _form.recipientName,
                  errorText: _form.errorFor('recipient_party_id'),
                  onTap: _pickRecipient,
                ),
                const SizedBox(height: AppSpacing.section),
                const SectionLabel(title: 'Dates'),
                OptionalDateField(
                  label: 'Échéance',
                  value: _form.dueOn,
                  errorText: _form.errorFor('due_on'),
                  onChanged: (day) =>
                      _form.setDates(due: day, clearDue: day == null),
                ),
                const SizedBox(height: AppSpacing.md),
                OptionalDateField(
                  label: 'Début de prestation',
                  value: _form.serviceFrom,
                  errorText: _form.errorFor('service_from'),
                  onChanged: (day) =>
                      _form.setDates(from: day, clearFrom: day == null),
                ),
                const SizedBox(height: AppSpacing.md),
                OptionalDateField(
                  label: 'Fin de prestation',
                  value: _form.serviceTo,
                  errorText: _form.errorFor('service_to'),
                  onChanged: (day) =>
                      _form.setDates(to: day, clearTo: day == null),
                ),
                const SizedBox(height: AppSpacing.section),
                SectionLabel(title: 'Lignes · ${_form.lines.length}'),
                for (var i = 0; i < _form.lines.length; i++) ...[
                  DraftLineCard(
                    index: i,
                    form: _form,
                    removable: _form.lines.length > 1,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppButton(
                  label: 'Ajouter une ligne',
                  style: AppButtonStyle.outline,
                  expanded: true,
                  onPressed: _form.addLine,
                ),
                const SizedBox(height: AppSpacing.md),
                InfoCard(
                  child: KeyValueRow(
                    label: 'Total HT indicatif',
                    value: _form.previewTotal().text,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'La TVA, le total TTC et le numéro sont fixés par le serveur '
                  'à l’émission.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              child: AppButton(
                label: widget.data.draft == null
                    ? 'Enregistrer le brouillon'
                    : 'Enregistrer les modifications',
                expanded: true,
                loading: model.busy,
                onPressed: _save,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
