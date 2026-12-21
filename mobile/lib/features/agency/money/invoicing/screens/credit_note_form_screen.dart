import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/invoice_parts.dart';
import '../models/payment_credit_input.dart';
import '../models/quantity.dart';
import '../viewmodels/credit_note_form_viewmodel.dart';

/// Émission d'un avoir sur une facture : total (toutes les quantités encore
/// créditables) ou partiel (quantités par ligne). Les montants sont repris
/// par le serveur sur les prix et taux de la facture.
class const CreditNoteFormScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<CreditNoteFormViewModel>();
    return SubPageScaffold(
      title: 'Émettre un avoir',
      fallbackRoute: MoneyRoutes.creditNotes,
      body: AsyncBody<CreditNoteContext>(
        state: model.state,
        onRetry: model.load,
        builder: (context, data) => _FormBody(data: data),
      ),
    );
  }
}

class const _FormBody({required final CreditNoteContext data})
    extends StatefulWidget {
  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState() extends State<_FormBody> {
  final _reason = TextEditingController();
  late final Map<String, TextEditingController> _quantities = {
    for (final line in widget.data.invoice.lines)
      line.id: TextEditingController(),
  };
  bool _full = true;
  String? _error;
  String? _reasonError;
  Map<String, String> _lineErrors = const {};

  @override
  void dispose() {
    _reason.dispose();
    for (final controller in _quantities.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int _remaining(InvoiceLine line) =>
      widget.data.remaining(line.id, line.quantityMilli);

  CreditNoteInput? _build() {
    final reason = _reason.text.trim();
    final reasonError = reason.length < 2 || reason.length > 255
        ? 'Le motif doit faire entre 2 et 255 caractères'
        : null;
    final lineErrors = <String, String>{};
    final lines = <CreditLineInput>[];
    if (!_full) {
      for (final line in widget.data.invoice.lines) {
        final text = _quantities[line.id]!.text.trim();
        if (text.isEmpty) continue;
        final quantity = Milli.parseQuantity(text);
        if (quantity == null) {
          lineErrors[line.id] = 'Quantité invalide (jusqu’à 3 décimales)';
        } else if (quantity > _remaining(line)) {
          lineErrors[line.id] =
              'Au plus ${Milli.formatQuantity(_remaining(line))} restant';
        } else {
          lines.add(CreditLineInput(line.id, quantity));
        }
      }
    }
    final incomplete = !_full && lines.isEmpty && lineErrors.isEmpty;
    setState(() {
      _reasonError = reasonError;
      _lineErrors = lineErrors;
      _error = incomplete
          ? 'Indiquez la quantité à créditer sur au moins une ligne.'
          : reasonError != null || lineErrors.isNotEmpty
          ? 'Corrigez les champs signalés.'
          : null;
    });
    if (reasonError != null || lineErrors.isNotEmpty || incomplete) return null;
    return CreditNoteInput(reason: reason, full: _full, lines: lines);
  }

  Future<void> _submit() async {
    final input = _build();
    if (input == null) return;
    final confirmed = await confirmAction(
      context,
      title: 'Émettre cet avoir ?',
      message:
          'Un avoir est un document figé : il ne pourra plus être modifié '
          'ni supprimé, et réduit le reste dû de la facture.',
      confirmLabel: 'Émettre l’avoir',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final model = context.read<CreditNoteFormViewModel>();
    final result = await model.issue(input);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Avoir émis.')));
        Navigator.of(context).pop(model.issued?.id);
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _error = message;
          _reasonError = fieldErrors['reason']?.firstOrNull;
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CreditNoteFormViewModel>();
    final invoice = widget.data.invoice;
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (_error case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.md),
              ],
              InfoCard(
                child: Column(
                  children: [
                    KeyValueRow(label: 'Facture', value: invoice.title),
                    KeyValueRow(
                      label: 'Total TTC',
                      value: invoice.totalGross.text,
                    ),
                    if (invoice.outstanding case final owed?)
                      KeyValueRow(
                        label: 'Reste dû (plafond de l’avoir)',
                        value: owed.text,
                        emphasized: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.section),
              const SectionLabel(title: 'Étendue'),
              ChoiceWrap(
                children: [
                  AppChoiceChip(
                    label: 'Avoir total',
                    selected: _full,
                    onSelected: () => setState(() => _full = true),
                  ),
                  AppChoiceChip(
                    label: 'Avoir partiel',
                    selected: !_full,
                    onSelected: () => setState(() => _full = false),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _full
                    ? 'Toutes les quantités encore créditables sont reprises.'
                    : 'Indiquez la quantité à créditer sur chaque ligne.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.palette.textMuted,
                ),
              ),
              if (!_full) ...[
                const SizedBox(height: AppSpacing.section),
                const SectionLabel(title: 'Lignes à créditer'),
                for (final line in invoice.lines) ...[
                  _LineField(
                    line: line,
                    currency: invoice.currency,
                    remainingMilli: _remaining(line),
                    controller: _quantities[line.id]!,
                    errorText: _lineErrors[line.id],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
              const SizedBox(height: AppSpacing.section),
              const SectionLabel(title: 'Motif'),
              AppTextField(
                label: 'Motif de l’avoir',
                placeholder: 'Ex. Erreur de facturation sur le mois de mars',
                controller: _reason,
                maxLength: 255,
                maxLines: 3,
                errorText: _reasonError,
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            child: AppButton(
              label: 'Émettre l’avoir',
              expanded: true,
              loading: model.busy,
              onPressed: _submit,
            ),
          ),
        ),
      ],
    );
  }
}

class const _LineField({
  required final InvoiceLine line,
  required final String currency,
  required final int remainingMilli,
  required final TextEditingController controller,
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final creditable = remainingMilli > 0;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(line.description, style: theme.textTheme.labelLarge),
          Text(
            '${Milli.formatQuantity(line.quantityMilli)} × '
            '${Money(line.unitPrice, currency).text} HT · '
            '${Milli.formatQuantity(remainingMilli)} restant',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (creditable)
            AppTextField(
              label: 'Quantité à créditer',
              placeholder: 'Ex. 1 ou 0,5',
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              errorText: errorText,
            )
          else
            Text(
              'Cette ligne est déjà entièrement créditée.',
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
