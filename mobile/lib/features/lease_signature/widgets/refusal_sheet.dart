import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/lease_signature.dart';

/// Le choix fait dans la feuille : motif de la liste fermée et précision.
class const RefusalChoice(final RefusalReason reason, final String note) {}

typedef RefusalSubmit = Future<String?> Function(
  BuildContext sheetContext,
  RefusalChoice choice,
);

/// Feuille « Refuser de signer » : [submit] envoie le refus ; elle renvoie un
/// message d'échec à garder à l'écran, ou null une fois le refus enregistré
/// (la feuille se referme alors).
Future<void> showRefusalSheet(
  BuildContext context, {
  required RefusalSubmit submit,
}) => showPlancheSheet<void>(
  context,
  title: 'Refuser de signer',
  builder: (_) => _RefusalForm(submit: submit),
);

class const _RefusalForm({required final RefusalSubmit submit})
    extends StatefulWidget {
  @override
  State<_RefusalForm> createState() => _RefusalFormState();
}

class _RefusalFormState() extends State<_RefusalForm> {
  final TextEditingController _note = TextEditingController();
  RefusalReason? _reason;
  bool _attempted = false;
  bool _busy = false;
  String? _failure;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final reason = _reason;
    setState(() => _attempted = true);
    if (reason == null || _busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final failure = await widget.submit(
      context,
      RefusalChoice(reason, _note.text),
    );
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            'L’agence sera informée de votre refus. Le bail reste en brouillon.',
            style: PlancheText.t2,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text('Motif *', style: PlancheText.label),
              Semantics(
                container: true,
                label: 'Motif du refus',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final reason in RefusalReason.values)
                      _ReasonOption(
                        reason: reason,
                        selected: _reason == reason,
                        onTap: _busy
                            ? null
                            : () => setState(() => _reason = reason),
                      ),
                  ],
                ),
              ),
              if (_attempted && _reason == null)
                Text(
                  'Choisissez un motif.',
                  style: PlancheText.error,
                  semanticsLabel: 'Erreur : choisissez un motif.',
                ),
            ],
          ),
          PlancheField(
            label: 'Précisions (facultatif)',
            placeholder: 'Ex. Le loyer ne correspond pas à l’annonce',
            controller: _note,
            multiline: true,
            maxLength: 500,
            enabled: !_busy,
            textCapitalization: TextCapitalization.sentences,
          ),
          if (failure != null)
            Text(failure, style: PlancheText.error, textAlign: TextAlign.start),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: PlancheGhostButton(
                  label: 'Annuler',
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  tone: PlancheGhostTone.neutral,
                ),
              ),
              Expanded(
                child: PlancheButton(
                  label: 'Confirmer le refus',
                  tone: PlancheButtonTone.destructive,
                  loading: _busy,
                  onPressed: _confirm,
                  expanded: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _ReasonOption({
  required final RefusalReason reason,
  required final bool selected,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: PlancheTappable(
        onTap: onTap,
        fill: true,
        minHeight: 44,
        selected: selected,
        semanticLabel: reason.label,
        focusRadius: 10,
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: selected
                ? PlancheColors.white
                : (pressed ? PlancheColors.pressed : null),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? PlancheColors.accent : Colors.transparent,
            ),
          ),
          child: Row(
            spacing: 10,
            children: [
              ExcludeSemantics(
                child: Icon(
                  selected
                      ? PlancheIcons.checkmarkCircleFill
                      : PlancheIcons.circle,
                  size: 18,
                  color: selected
                      ? PlancheColors.accentDark
                      : PlancheColors.muted,
                ),
              ),
              Expanded(
                child: Text(
                  reason.label,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: PlancheColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
