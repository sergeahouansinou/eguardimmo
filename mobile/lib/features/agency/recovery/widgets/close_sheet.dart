import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_button.dart';
import '../../forms/select_field.dart';
import '../models/case_commands.dart';
import '../models/recovery_enums.dart';
import 'field_set.dart';
import 'recovery_icons.dart';

/// Clôture définitive : dossier clôturé ou créance irrécouvrable, avec un
/// motif choisi ou libre.
class const CloseSheet({super.key}) extends StatefulWidget {
  @override
  State<CloseSheet> createState() => _CloseSheetState();
}

class _CloseSheetState() extends State<CloseSheet> {
  final _reason = TextEditingController();
  CaseStatus _outcome = CaseStatus.closed;
  String? _picked;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _setOutcome(CaseStatus outcome) => setState(() {
    _outcome = outcome;
    _picked = null;
    _reason.clear();
  });

  void _pick(String? reason) => setState(() {
    _picked = reason;
    _reason.text = reason ?? '';
  });

  void _submit() {
    final typed = _reason.text.trim();
    Navigator.of(context).pop(
      CloseCommand(
        status: _outcome,
        reason: typed.isEmpty ? CloseReasons.outcomeLabel(_outcome) : typed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reasons = CloseReasons.of(_outcome);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Clôturer le dossier',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        _Segments(
          labels: [
            CloseReasons.outcomeLabel(CaseStatus.closed),
            CloseReasons.outcomeLabel(CaseStatus.uncollectible),
          ],
          selected: _outcome == CaseStatus.closed ? 0 : 1,
          onSelected: (index) => _setOutcome(
            index == 0 ? CaseStatus.closed : CaseStatus.uncollectible,
          ),
        ),
        SelectField<String>(
          label: 'Motif',
          options: [
            for (final reason in reasons)
              SelectOption(value: reason, label: reason),
          ],
          value: _picked,
          onChanged: _pick,
        ),
        FieldSet(
          children: [
            FieldInline(
              label: 'Précision (facultatif)',
              child: FieldText(
                controller: _reason,
                placeholder: 'Motif libre',
                maxLength: 255,
                onChanged: (_) => setState(() => _picked = null),
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(RecoveryIcons.info, size: 14, color: p.textSubtle),
            ),
            Expanded(
              child: Text(
                'Un dossier clôturé ne peut plus être rouvert ; les créances '
                'sont libérées et les liens de transmission révoqués.',
                style: Theme.of(context).textTheme.bodySmall!
                    .copyWith(color: p.textSubtle),
              ),
            ),
          ],
        ),
        AppButton(
          label: 'Clôturer le dossier',
          expanded: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class const _Segments({
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          spacing: 2,
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  label: labels[i],
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onSelected(i),
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: i == selected ? p.surface : null,
                          border: i == selected
                              ? Border.all(color: p.border)
                              : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            labels[i],
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium!
                                .copyWith(
                                  fontWeight: i == selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
