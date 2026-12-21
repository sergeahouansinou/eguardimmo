import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../models/amount_parser.dart';
import '../../widgets/amount_field.dart';
import '../../widgets/date_field.dart';
import '../models/payment_commands.dart';

Future<RefundCommand?> askRefund(
  BuildContext context, {
  required String leaseId,
  required Money advance,
}) => showAppSheet<RefundCommand>(
  context,
  builder: (_) => _RefundSheet(leaseId: leaseId, advance: advance),
);

class const _RefundSheet({
  required final String leaseId,
  required final Money advance,
}) extends StatefulWidget {
  @override
  State<_RefundSheet> createState() => _RefundSheetState();
}

class _RefundSheetState() extends State<_RefundSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: AmountParser.format(
      widget.advance.minor,
      currency: widget.advance.currency,
    ),
  );
  final _reference = TextEditingController();
  DateTime? _date;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final minor = AmountField.read(_amount, widget.advance.currency);
    if (minor == null) return;
    Navigator.of(context).pop(
      RefundCommand(
        leaseId: widget.leaseId,
        amountMinor: minor,
        refundedOn: _date == null ? null : Formatters.isoDate(_date!),
        reference: _reference.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Rembourser l’avance',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Avance disponible sur le bail : ${widget.advance.text}.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AmountField(
            controller: _amount,
            currency: widget.advance.currency,
            maxMinor: widget.advance.minor,
          ),
          const SizedBox(height: AppSpacing.md),
          DateField(
            label: 'Date du remboursement (facultatif)',
            value: _date,
            placeholder: 'Aujourd’hui par défaut',
            firstDate: DateTime(2000),
            lastDate: DateTime(now.year, now.month, now.day),
            onChanged: (date) => setState(() => _date = date),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Référence (facultatif)',
            placeholder: 'Ex. VIR-REMB-2026-03',
            controller: _reference,
            maxLength: 120,
          ),
          const SizedBox(height: AppSpacing.md),
          const InlineMessage(
            message: 'Réservé au propriétaire, à l’administrateur et au comptable dont le compte a la double authentification activée.',
            tone: PillTone.info,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(label: 'Continuer', expanded: true, onPressed: _submit),
        ],
      ),
    );
  }
}
