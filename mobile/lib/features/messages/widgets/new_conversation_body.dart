import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../messages_copy.dart';
import '../viewmodels/new_thread_viewmodel.dart';

/// Partie commune de « Nouvelle conversation » : objet, message, erreurs de
/// saisie, démarrage et annulation. [recipient] porte le choix du
/// destinataire, propre au profil.
class const NewConversationBody({
  super.key,
  required final Widget recipient,
  required final bool submitting,
  required final String? error,
  required final Future<void> Function(String subject, String body) onStart,
  required final VoidCallback onCancel,
  final bool showNotice = false,
}) extends StatefulWidget {
  @override
  State<NewConversationBody> createState() => _NewConversationBodyState();
}

class _NewConversationBodyState() extends State<NewConversationBody> {
  static const _subjectProblem =
      'L’objet est obligatoire (${NewThreadViewModel.subjectMaxLength} caractères maximum).';
  static const _bodyProblem = 'Le message ne peut pas être vide.';

  final _subject = TextEditingController();
  final _body = TextEditingController();
  bool _attempted = false;

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _subjectValid {
    final text = _subject.text.trim();
    return text.isNotEmpty &&
        text.length <= NewThreadViewModel.subjectMaxLength;
  }

  bool get _bodyValid => _body.text.trim().isNotEmpty;

  Future<void> _start() async {
    setState(() => _attempted = true);
    if (!_subjectValid || !_bodyValid) return;
    await widget.onStart(_subject.text, _body.text);
  }

  @override
  Widget build(BuildContext context) {
    return PlancheSheetPanel(
      children: [
        widget.recipient,
        PlancheField(
          label: 'Objet',
          placeholder: 'Ex. Quittance de novembre',
          controller: _subject,
          isRequired: true,
          maxLength: NewThreadViewModel.subjectMaxLength,
          textInputAction: TextInputAction.next,
          error: _attempted && !_subjectValid ? _subjectProblem : null,
          onChanged: (_) => setState(() {}),
        ),
        PlancheField(
          label: 'Message',
          placeholder: 'Écrivez votre message…',
          controller: _body,
          isRequired: true,
          multiline: true,
          maxLength: NewThreadViewModel.bodyMaxLength,
          error: _attempted && !_bodyValid ? _bodyProblem : null,
          onChanged: (_) => setState(() {}),
        ),
        if (widget.showNotice)
          const PlancheNote(
            icon: PlancheIcons.infoCircle,
            text: '$notANoticeText Le message reste dans votre historique.',
          ),
        if (widget.error case final message?)
          PlancheNote(
            icon: PlancheIcons.exclamationmarkCircle,
            tone: PlancheTone.danger,
            text: message,
          ),
        PlancheButton(
          label: 'Démarrer la conversation',
          expanded: true,
          loading: widget.submitting,
          onPressed: _start,
        ),
        PlancheGhostButton(
          label: 'Annuler',
          tone: PlancheGhostTone.neutral,
          underline: false,
          expanded: true,
          onPressed: widget.submitting ? null : widget.onCancel,
        ),
      ],
    );
  }
}
