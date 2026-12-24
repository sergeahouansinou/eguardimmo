import 'package:flutter/material.dart';

import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_enums.dart';
import '../viewmodels/invite_form.dart';

/// Prénom et nom côte à côte, séparés par un filet (`.row>.fld`).
class const InviteNameRow({super.key, required final InviteFormController form})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Cell(
                label: 'Prénom',
                error: form.firstError,
                child: AgTextInput(
                  controller: form.first,
                  placeholder: 'Ex : Thomas',
                  semanticLabel: 'Prénom',
                  maxLength: nameMax,
                  invalid: form.firstError != null,
                  capitalization: TextCapitalization.words,
                  onChanged: (_) => form.edited('first_name'),
                ),
              ),
            ),
            const VerticalDivider(width: 1, color: AgC.line),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: _Cell(
                  label: 'Nom',
                  error: form.lastError,
                  child: AgTextInput(
                    controller: form.last,
                    placeholder: 'Ex : Girard',
                    semanticLabel: 'Nom',
                    maxLength: nameMax,
                    invalid: form.lastError != null,
                    capitalization: TextCapitalization.words,
                    onChanged: (_) => form.edited('last_name'),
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

class const _Cell({
  required final String label,
  required final String? error,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              children: const [
                TextSpan(
                  text: '\u00a0*',
                  style: TextStyle(color: AgC.error),
                ),
              ],
            ),
            style: AgText.tiny,
          ),
          child,
          if (error != null) Text(error!, style: AgText.error),
        ],
      ),
    );
  }
}

class const InviteEmailRow({
  super.key,
  required final InviteFormController form,
  required final String label,
  required final String placeholder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AgFieldRow(
      label: label,
      required: true,
      error: form.emailError,
      child: AgTextInput(
        controller: form.email,
        placeholder: placeholder,
        semanticLabel: label,
        keyboardType: TextInputType.emailAddress,
        maxLength: emailMax,
        invalid: form.emailError != null,
        action: TextInputAction.next,
        onChanged: (_) => form.edited('email'),
      ),
    );
  }
}

class const InviteRoleRow({
  super.key,
  required final InviteFormController form,
  required final String label,
  required final VoidCallback onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final MemberRole? role = form.role;
    return AgFieldRow(
      label: label,
      required: true,
      error: form.roleError,
      child: AgPickerField(
        semanticLabel: 'Choisir un rôle',
        icon: AgIcons.person,
        value: role?.label,
        placeholder: 'Sélectionner un rôle',
        invalid: form.roleError != null,
        onTap: onPick,
      ),
    );
  }
}

class const InviteMessageRow({
  super.key,
  required final InviteFormController form,
  final bool counter = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AgFieldRow(
      label: 'Message personnel',
      stacked: true,
      error: form.messageError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AgTextInput(
            controller: form.message,
            placeholder:
                'Ex : Bonjour Thomas, voici ton accès pour suivre nos mandats.',
            semanticLabel: 'Message personnel',
            maxLength: messageMax,
            maxLines: 3,
            capitalization: TextCapitalization.sentences,
            onChanged: (_) => form.edited('message'),
          ),
          if (counter)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${form.message.text.length} / $messageMax',
                style: AgText.tiny,
              ),
            ),
        ],
      ),
    );
  }
}
