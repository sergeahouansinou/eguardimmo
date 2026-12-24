import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../models/intervention_parts.dart';
import '../../shared/planche/planche.dart';

/// « Commentaires » : fil des commentaires (acteur par son rôle, jamais par
/// son nom), visibilité locataire et saisie d'un nouveau commentaire.
class const RequestComments({
  super.key,
  required final List<InterventionEvent> events,
  required final Future<WriteResult> Function(String text, bool tenantVisible)?
  onSend,
}) extends StatefulWidget {
  @override
  State<RequestComments> createState() => _RequestCommentsState();
}

class _RequestCommentsState() extends State<RequestComments> {
  final _text = TextEditingController();
  bool _tenantVisible = false;
  bool _tried = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final send = widget.onSend;
    if (send == null) return;
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _tried = true);
      return;
    }
    final result = await send(text, _tenantVisible);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        _text.clear();
        setState(() => _tried = false);
        showPlancheToast(context, 'Commentaire ajouté');
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final comments = [
      for (final event in widget.events)
        if (event.kind == EventKind.comment) event,
    ];
    return PlancheCard(
      boxed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (comments.isEmpty)
            const Text('Aucun commentaire.', style: PlancheText.t2),
          for (final comment in comments) _CommentTile(comment),
          if (widget.onSend != null) ...[
            PlancheSwitchRow(
              label: 'Visible par le locataire',
              value: _tenantVisible,
              onChanged: (value) => setState(() => _tenantVisible = value),
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheTextInput(
                    controller: _text,
                    boxed: true,
                    maxLength: 500,
                    hint: 'Ajouter un commentaire…',
                    semanticLabel: 'Ajouter un commentaire',
                    invalid: _tried,
                    onChanged: (_) {
                      if (_tried) setState(() => _tried = false);
                    },
                  ),
                ),
                PlancheHeaderAction(
                  icon: PlancheIcons.sendFill,
                  tooltip: 'Envoyer le commentaire',
                  accent: true,
                  onPressed: _send,
                ),
              ],
            ),
            if (_tried)
              const Text('Saisissez un commentaire.', style: PlancheText.error),
          ],
        ],
      ),
    );
  }
}

class const _CommentTile(final InterventionEvent event)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 2,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(event.actor.label, style: PlancheText.t1),
                PlancheBadge(
                  label: event.visibleToTenant
                      ? 'Visible locataire'
                      : 'Interne',
                  tone: event.visibleToTenant
                      ? PlancheTone.info
                      : PlancheTone.warning,
                ),
              ],
            ),
            Text(Formatters.dateTime(event.createdAt), style: PlancheText.t3),
            Text(event.text, style: PlancheText.body),
          ],
        ),
      ),
    );
  }
}
