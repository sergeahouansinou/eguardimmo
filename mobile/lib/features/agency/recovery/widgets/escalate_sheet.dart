import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_button.dart';
import '../models/case_commands.dart';
import '../models/case_phase.dart';
import 'field_set.dart';
import 'recovery_icons.dart';

/// Passage à une phase plus avancée : l'escalade s'enregistre comme une
/// diligence du jour (relance, mise en demeure, acte de commissaire).
class const EscalateSheet({super.key, required final List<CasePhase> phases})
    extends StatefulWidget {
  @override
  State<EscalateSheet> createState() => _EscalateSheetState();
}

class _EscalateSheetState() extends State<EscalateSheet> {
  final _note = TextEditingController();
  late CasePhase? _picked = widget.phases.firstOrNull;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final phase = _picked;
    if (phase == null) {
      setState(() => _error = 'Choisissez la phase.');
      return;
    }
    Navigator.of(context)
        .pop(EscalateCommand(phase: phase, note: _note.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Escalader la phase',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Column(
          children: [
            for (final phase in widget.phases)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: phase == _picked,
                label: phase.escalationLabel,
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => setState(() {
                    _picked = phase;
                    _error = null;
                  }),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Row(
                      spacing: 10,
                      children: [
                        Icon(
                          phase == _picked
                              ? RecoveryIcons.done
                              : RecoveryIcons.radioOff,
                          size: 20,
                          color: phase == _picked
                              ? p.onPrimarySoft
                              : p.textSubtle,
                        ),
                        Expanded(
                          child: Text(
                            phase.escalationLabel,
                            style: Theme.of(context).textTheme.bodyLarge!
                                .copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        FieldSet(
          children: [
            FieldBlock(
              label: 'Note (facultatif)',
              child: FieldText(
                controller: _note,
                placeholder: 'Ex. recommandé avec accusé de réception',
                maxLength: 500,
              ),
            ),
          ],
        ),
        if (_error case final message?) FieldError(message: message),
        AppButton(label: 'Escalader', expanded: true, onPressed: _submit),
      ],
    );
  }
}
