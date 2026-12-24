import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/inspection_remark.dart';

final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Feuille « Envoyer le rapport » : raccourci vers le locataire, adresse
/// libre, Annuler / Envoyer. Rend l'adresse saisie, ou null si annulé.
Future<String?> showSendReportSheet(
  BuildContext context, {
  required String? tenantName,
  required String? tenantEmail,
}) => showPlancheSheet<String>(
  context,
  builder: (sheet) => _SendSheet(
    tenantName: tenantName,
    tenantEmail: tenantEmail,
    onSend: (email) => Navigator.of(sheet).pop(email),
    onCancel: () => Navigator.of(sheet).pop(),
  ),
);

class const _SendSheet({
  required final String? tenantName,
  required final String? tenantEmail,
  required final ValueChanged<String> onSend,
  required final VoidCallback onCancel,
}) extends StatefulWidget {
  @override
  State<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState() extends State<_SendSheet> {
  late final _email = TextEditingController(text: widget.tenantEmail ?? '');
  bool _tried = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() {
    final value = _email.text.trim();
    if (!_emailPattern.hasMatch(value)) {
      setState(() => _tried = true);
      return;
    }
    widget.onSend(value);
  }

  @override
  Widget build(BuildContext context) {
    final bad = _tried && !_emailPattern.hasMatch(_email.text.trim());
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSheetTitle('Envoyer le rapport'),
            PlancheSheetBody(
              children: [
                if (widget.tenantName case final name?
                    when widget.tenantEmail != null)
                  _TenantShortcut(
                    name: name,
                    email: widget.tenantEmail!,
                    onTap: () => setState(() {
                      _email.text = widget.tenantEmail!;
                    }),
                  ),
                const Text('Ou saisir une adresse', style: PlancheText.t3),
                PlancheFieldGroup(
                  children: [
                    PlancheField(
                      label: 'Adresse e-mail',
                      required: true,
                      error: bad
                          ? 'Veuillez saisir une adresse e-mail valide.'
                          : null,
                      child: PlancheTextInput(
                        controller: _email,
                        hint: 'email@exemple.fr',
                        semanticLabel: 'Adresse e-mail',
                        keyboardType: TextInputType.emailAddress,
                        invalid: bad,
                        onChanged: (_) {
                          if (_tried) setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      flex: 10,
                      child: PlancheOutlineButton(
                        label: 'Annuler',
                        onPressed: widget.onCancel,
                      ),
                    ),
                    Expanded(
                      flex: 14,
                      child: PlancheButton(
                        label: 'Envoyer',
                        icon: PlancheIcons.send,
                        onPressed: _send,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _TenantShortcut({
  required final String name,
  required final String email,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Utiliser l’adresse de $name',
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: PlancheColors.border),
        ),
        child: Row(
          spacing: 10,
          children: [
            PlancheAvatar(initials: _initials(name), small: true),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t1.copyWith(fontSize: 13),
                  ),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t3,
                  ),
                ],
              ),
            ),
            const ExcludeSemantics(
              child: Icon(
                PlancheIcons.chevron,
                size: 16,
                color: PlancheColors.chevron,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }
}

typedef AnswerInput = ({RemarkAnswer answer, String body});

/// Feuille « Répondre à la remarque » : décision, texte de 2 à 1 000
/// caractères, Annuler / Envoyer la réponse.
Future<AnswerInput?> showAnswerSheet(BuildContext context) =>
    showPlancheSheet<AnswerInput>(
      context,
      builder: (sheet) => _AnswerSheet(
        onSend: (input) => Navigator.of(sheet).pop(input),
        onCancel: () => Navigator.of(sheet).pop(),
      ),
    );

class const _AnswerSheet({
  required final ValueChanged<AnswerInput> onSend,
  required final VoidCallback onCancel,
}) extends StatefulWidget {
  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState() extends State<_AnswerSheet> {
  final _body = TextEditingController();
  RemarkAnswer _answer = RemarkAnswer.accepted;
  bool _tried = false;

  bool get _valid {
    final length = _body.text.trim().length;
    return length >= 2 && _body.text.length <= 1000;
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  void _send() {
    if (!_valid) {
      setState(() => _tried = true);
      return;
    }
    widget.onSend((answer: _answer, body: _body.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final bad = _tried && !_valid;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSheetTitle('Répondre à la remarque'),
            PlancheSheetBody(
              children: [
                PlancheSegments<RemarkAnswer>(
                  semanticLabel: 'Décision',
                  selected: _answer,
                  onSelected: (value) => setState(() => _answer = value),
                  options: [
                    for (final answer in RemarkAnswer.values)
                      (answer, answer.verb),
                  ],
                ),
                PlancheFieldGroup(
                  children: [
                    PlancheField(
                      label: 'Réponse au locataire',
                      required: true,
                      stacked: true,
                      error: bad
                          ? 'La réponse doit comporter entre 2 et 1 000 caractères.'
                          : null,
                      child: PlancheTextInput(
                        controller: _body,
                        boxed: true,
                        maxLines: 4,
                        hint:
                            'Ex. : le volet sera réparé avant le 30 novembre.',
                        semanticLabel: 'Réponse au locataire',
                        invalid: bad,
                        onChanged: (_) {
                          if (_tried) setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      flex: 10,
                      child: PlancheOutlineButton(
                        label: 'Annuler',
                        onPressed: widget.onCancel,
                      ),
                    ),
                    Expanded(
                      flex: 14,
                      child: PlancheButton(
                        label: 'Envoyer la réponse',
                        onPressed: _send,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
