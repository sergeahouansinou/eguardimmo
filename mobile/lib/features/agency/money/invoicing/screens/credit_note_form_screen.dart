import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/state_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../forms/select_field.dart';
import '../../money_route_names.dart';
import '../models/invoice_enums.dart';
import '../models/invoice_row.dart';
import '../viewmodels/credit_note_form_viewmodel.dart';
import '../widgets/choice_parts.dart';
import '../widgets/credit_note_form_parts.dart';
import '../widgets/feedback_parts.dart';
import '../widgets/invoice_labels.dart';
import '../widgets/invoicing_icons.dart';
import '../widgets/list_parts.dart';

/// Nouvel avoir : facture à créditer, type (total ou par ligne), motif et
/// envoi. Les montants affichés sont indicatifs ; le serveur reprend prix et
/// taux de la facture, numérote et fige l'avoir.
class const CreditNoteFormScreen({super.key, final String? invoiceId})
    extends StatefulWidget {
  @override
  State<CreditNoteFormScreen> createState() => _CreditNoteFormScreenState();
}

class _CreditNoteFormScreenState() extends State<CreditNoteFormScreen> {
  final _reason = TextEditingController();
  bool _invoiceMissing = false;
  bool _reasonInvalid = false;
  String? _error;

  CreditNoteFormViewModel get _model => context.read<CreditNoteFormViewModel>();

  @override
  void initState() {
    super.initState();
    final id = widget.invoiceId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_model.selectInvoice(id));
      });
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final model = _model;
    final preview = model.preview;
    final reason = _reason.text.trim();
    final problem = model.context == null
        ? null
        : (preview?.gross.minor ?? 0) <= 0
        ? 'Sélectionnez au moins une unité à créditer.'
        : model.overOutstanding
        ? 'Réduisez le montant : un avoir ne peut pas dépasser le reste dû.'
        : null;
    setState(() {
      _invoiceMissing = model.context == null;
      _error = problem;
      _reasonInvalid =
          !_invoiceMissing &&
          problem == null &&
          (reason.length < 2 || reason.length > 255);
    });
    if (_invoiceMissing || problem != null || _reasonInvalid) return;
    final (result, outcome) = await model.issue(reason);
    if (!mounted) return;
    switch (result) {
      case WriteDone() when outcome != null:
        showInvoicingToast(context, _announce(outcome));
        Navigator.pop(context, outcome.note.id);
      case WriteRefused(:final message, :final fieldErrors):
        setState(
          () => _error = fieldErrors.values.firstOrNull?.firstOrNull ?? message,
        );
      case WriteDone() || WriteIgnored():
        break;
    }
  }

  String _announce(CreditIssueOutcome outcome) {
    final model = _model;
    final invoice = model.context!.invoice;
    final recipient = _recipientOf(invoice.id);
    return 'Avoir ${outcome.note.title} de ${outcome.note.totalGross.text} émis'
        '${outcome.originCancelled ? ' · facture ${invoice.title} annulée' : ''}'
        '${outcome.sent ? ' · envoyé à $recipient' : ''}'
        '${outcome.sendError != null ? ' · envoi impossible : ${outcome.sendError}' : ''}';
  }

  String _recipientOf(String invoiceId) {
    for (final row in _model.state.dataOrNull ?? const <InvoiceRow>[]) {
      if (row.id == invoiceId) return row.recipientLabel;
    }
    return 'son destinataire';
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CreditNoteFormViewModel>();
    return SubPageScaffold(
      title: 'Nouvel avoir',
      fallbackRoute: MoneyRoutes.creditNotes,
      body: AsyncBody<List<InvoiceRow>>(
        state: model.state,
        onRetry: model.load,
        skeleton: SkeletonKind.detail,
        builder: (context, rows) => _Body(
          rows: rows,
          model: model,
          reason: _reason,
          invoiceMissing: _invoiceMissing,
          reasonInvalid: _reasonInvalid,
          error: _error,
          onChanged: () => setState(() {
            _error = null;
            _reasonInvalid = false;
            _invoiceMissing = false;
          }),
        ),
      ),
      footer: AppButton(
        label: 'Émettre l’avoir',
        expanded: true,
        loading: model.busy,
        onPressed: _submit,
      ),
    );
  }
}

class const _Body({
  required final List<InvoiceRow> rows,
  required final CreditNoteFormViewModel model,
  required final TextEditingController reason,
  required final bool invoiceMissing,
  required final bool reasonInvalid,
  required final String? error,
  required final VoidCallback onChanged,
}) extends StatelessWidget {
  static String _summary(InvoiceRow row) => [
    row.recipientLabel,
    row.state == InvoiceState.overdue
        ? 'En retard'
        : InvoiceLabels.badge(row.status),
    if (row.outstanding case final due?) 'Reste ${due.text}',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final data = model.context;
    final preview = model.preview;
    const gap = SizedBox(height: AppSpacing.section);
    final danger = theme.textTheme.bodySmall?.copyWith(color: p.onDangerSoft);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (rows.isEmpty)
          const EmptyNotice(
            icon: InvoicingIcons.creditNote,
            title: 'Aucune facture à créditer',
            message: 'Seules les factures émises ou partiellement payées, avec un reste dû, sont créditables.',
          )
        else
          SelectField<String>(
            label: 'Facture à créditer *',
            placeholder: 'Choisir la facture',
            value: model.selectedId,
            searchFrom: 0,
            errorText: invoiceMissing
                ? 'Choisissez la facture à créditer.'
                : null,
            options: [
              for (final row in rows)
                SelectOption(
                  value: row.id,
                  label: row.title,
                  hint: _summary(row),
                ),
            ],
            onChanged: (id) {
              onChanged();
              unawaited(model.selectInvoice(id!));
            },
          ),
        for (final row in rows)
          if (row.id == model.selectedId)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(_summary(row), style: theme.textTheme.bodySmall),
            ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Text(
            'Seules les factures émises ou partiellement payées, avec un reste dû, sont créditables ; le brouillon s’abandonne.',
            style: theme.textTheme.labelSmall,
          ),
        ),
        if (model.loadingContext)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.section),
            child: Skeleton(kind: SkeletonKind.detail),
          ),
        if (model.contextError case final message?)
          StateMessage(
            message: message,
            actionLabel: 'Réessayer',
            onAction: () => unawaited(
              model.selectedId == null
                  ? Future<void>.value()
                  : model.selectInvoice(model.selectedId!, force: true),
            ),
          ),
        if (data != null && preview != null) ...[
          gap,
          const SectionLabel(title: 'Type d’avoir'),
          SegmentedChoice<bool>(
            options: const [
              ('Total (solde dû)', true),
              ('Partiel (par ligne)', false),
            ],
            selected: model.full,
            onChanged: (full) {
              onChanged();
              model.setFull(full);
            },
          ),
          if (!model.full) ...[
            const SizedBox(height: AppSpacing.md),
            CreditLinesCard(
              context: data,
              quantities: model.quantities,
              onStep: (id, direction) {
                onChanged();
                model.step(id, direction);
              },
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          CreditTotalsCard(
            preview: preview,
            outstanding: model.outstanding ?? Money(0, data.currency),
            full: model.full,
          ),
          if (model.overOutstanding)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                'L’avoir (${preview.gross.text}) dépasse le reste dû de la facture (${(model.outstanding ?? Money(0, data.currency)).text}).',
                style: danger,
              ),
            ),
          gap,
          const SectionLabel(title: 'Motif'),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Motif de l’avoir *', style: theme.textTheme.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: reason,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 255,
                  buildCounter: (
                    context, {
                    required currentLength,
                    required isFocused,
                    required maxLength,
                  }) => null,
                  onChanged: (_) => onChanged(),
                  decoration: const InputDecoration(
                    hintText:
                        'Ex. remise commerciale, facture émise par erreur…',
                  ),
                ),
                ListenableBuilder(
                  listenable: reason,
                  builder: (context, _) => Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${reason.text.trim().length} / 255',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
                if (reasonInvalid)
                  Text(
                    'Le motif doit comporter entre 2 et 255 caractères.',
                    style: danger,
                  ),
                const SizedBox(height: AppSpacing.md),
                SwitchRow(
                  title: 'Envoyer au destinataire',
                  subtitle: 'E-mail avec le PDF de l’avoir.',
                  value: model.send,
                  onChanged: model.setSend,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const InfoNote(
            text: 'Le numéro AF est attribué à l’émission ; l’avoir est ensuite figé et ne peut plus être supprimé.',
          ),
        ],
        if (error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
      ],
    );
  }
}
