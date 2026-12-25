import 'package:flutter/material.dart';

import '../../../kit/kit_overlays.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_enums.dart';
import 'lease_detail_atoms.dart';
import 'lease_detail_texts.dart';

typedef LeaseRejecter = Future<String?> Function(InsuranceRejection reason);

/// Feuille « Motif du refus » : un motif obligatoire, puis « Refuser ».
/// Renvoie `true` quand le refus a été enregistré.
Future<bool?> showLeaseRejectSheet(
  BuildContext context, {
  required LeaseRejecter onReject,
}) => showKitSheet<bool>(
  context,
  builder: (_) => _RejectSheet(onReject: onReject),
);

class const _RejectSheet({required final LeaseRejecter onReject})
    extends StatefulWidget {
  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState() extends State<_RejectSheet> {
  InsuranceRejection? _reason;
  bool _busy = false;
  String? _error;

  Future<void> _reject() async {
    final reason = _reason;
    if (reason == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onReject(reason);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSheetTitle('Motif du refus'),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final reason in InsuranceRejection.values)
                  _ReasonRow(
                    label: LeaseDetailTexts.rejectionLabel(reason),
                    selected: reason == _reason,
                    onTap: _busy
                        ? null
                        : () => setState(() => _reason = reason),
                  ),
              ],
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(_error!, style: KitText.error),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: LeaseOutlineButton(
                  label: 'Annuler',
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              ),
              Expanded(
                child: LeaseOutlineButton(
                  label: 'Refuser',
                  color: KitColors.error,
                  borderColor: KitColors.error,
                  onPressed: _reason == null || _busy ? null : _reject,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _ReasonRow({
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? KitColors.accentFill : Colors.transparent,
                  border: Border.all(
                    color: selected ? KitColors.accent : KitColors.control,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        LeaseIcons.check,
                        size: 12,
                        color: KitColors.onAccent,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    color: KitColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
