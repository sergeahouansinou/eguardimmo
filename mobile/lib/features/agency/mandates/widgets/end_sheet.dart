import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate_commands.dart';
import 'sheet_parts.dart';

const _reasons = [
  'Vente du bien',
  'Reprise par le propriétaire',
  'Changement d’agence',
  'Manquement',
];

/// « Mettre fin au mandat » : préavis, date de fin, motif, fin amiable.
/// Renvoie la commande validée ; l'aperçu de la clôture suit.
class const EndSheet({super.key, required final int noticeMonths})
    extends StatefulWidget {
  @override
  State<EndSheet> createState() => _EndSheetState();
}

class _EndSheetState() extends State<EndSheet> {
  late DateTime? _notice = mandateToday();
  late DateTime? _effective = addMonthsClamped(
    mandateToday(),
    widget.noticeMonths,
  );
  int _reason = 0;
  bool _amicable = false;
  String? _error;

  void _submit() {
    final notice = _notice;
    final effective = _effective;
    if (notice == null || effective == null) {
      setState(
        () => _error = 'Renseignez la date du préavis et la date de fin.',
      );
      return;
    }
    if (effective.isBefore(notice)) {
      setState(() => _error = 'La fin ne peut pas précéder le préavis.');
      return;
    }
    final earliest = addMonthsClamped(
      notice,
      widget.noticeMonths,
    ).subtract(const Duration(days: 1));
    final earliestDay = DateTime(earliest.year, earliest.month, earliest.day);
    if (!_amicable && effective.isBefore(earliestDay)) {
      setState(
        () => _error =
            'Préavis de ${widget.noticeMonths} mois : la fin ne peut pas intervenir avant le ${MandateText.day(earliestDay)}, sauf fin amiable.',
      );
      return;
    }
    Navigator.of(context).pop(
      TerminateCommand(
        noticeGivenOn: notice,
        effectiveOn: effective,
        reason: _reasons[_reason],
        amicable: _amicable,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MandateSheet(
    title: 'Mettre fin au mandat',
    confirmLabel: 'Mettre fin',
    danger: true,
    onConfirm: _submit,
    children: [
      KitFieldGroup(
        children: [
          KitFieldPair(
            leftLabel: 'Préavis donné le',
            leftRequired: true,
            left: MandateDateField(
              value: _notice,
              label: 'Préavis donné le',
              first: DateTime(2000),
              last: mandateToday(),
              onChanged: (date) => setState(() => _notice = date),
            ),
            rightLabel: 'Prend fin le',
            rightRequired: true,
            right: MandateDateField(
              value: _effective,
              label: 'Prend fin le',
              first: _notice ?? DateTime(2000),
              last: DateTime(2200, 12, 31),
              onChanged: (date) => setState(() => _effective = date),
            ),
          ),
          KitFieldColumn(
            label: 'Motif',
            required: true,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < _reasons.length; i++)
                  _Chip(
                    label: _reasons[i],
                    selected: i == _reason,
                    onTap: () => setState(() => _reason = i),
                  ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fin amiable',
                          style: KitText.title.copyWith(
                            fontSize: 13,
                            height: 18 / 13,
                          ),
                        ),
                        Text(
                          'Sans respecter le préavis de ${widget.noticeMonths} mois',
                          style: KitText.tiny,
                        ),
                      ],
                    ),
                  ),
                  KitSwitch(
                    value: _amicable,
                    label: 'Fin amiable',
                    onChanged: (value) => setState(() => _amicable = value),
                  ),
                ],
              ),
            ),
          ),
          if (_error case final message?) SheetError(message: message),
        ],
      ),
    ],
  );
}

class const _Chip({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? EgBrightness.pick(
                  const Color(0xFFEDF5F7),
                  EgTokens.darkActionSubtle,
                )
              : KitColors.card,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? KitColors.accent : KitColors.border,
          ),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? KitColors.accentDark : KitColors.text2,
            ),
          ),
        ),
      ),
    ),
  );
}
