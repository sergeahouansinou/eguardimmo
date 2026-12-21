import 'package:flutter/material.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/widgets/field_sheet.dart';
import '../models/team_commands.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import 'team_form_sheet.dart';

const _nameMax = 60;
const _noCivility = '';

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? _required(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Ce champ est obligatoire.';
  if (text.length > _nameMax) return '$_nameMax caractères au maximum.';
  return null;
}

String? _optionalText(String? value, {required int max}) =>
    (value?.trim().length ?? 0) > max ? '$max caractères au maximum.' : null;

String? _validEmail(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Saisissez une adresse e-mail.';
  if (text.length > 120 || !_email.hasMatch(text)) {
    return 'Saisissez une adresse e-mail valide.';
  }
  return null;
}

const planQuotaMessage =
    'Tous les sièges de votre formule sont utilisés. Choisissez une formule '
    'qui en comprend davantage pour inviter un membre de plus.';

GuardedOutcome _withOfferMessage(GuardedOutcome outcome) => switch (outcome) {
  GuardedRefused(:final code) when code == 'plan_quota_reached' =>
    const GuardedRefused(
      planQuotaMessage,
      status: 409,
      code: 'plan_quota_reached',
    ),
  _ => outcome,
};

Future<bool> showInviteSheet(BuildContext context, TeamViewModel viewModel) =>
    showTeamFormSheet(
      context,
      title: 'Inviter un membre',
      intro:
          'Un e-mail d’invitation, valable 7 jours, lui est envoyé. Il aura '
          'accès à toute l’agence.',
      submitLabel: 'Envoyer l’invitation',
      entries: [
        TextEntry(
          SheetField(
            key: 'email',
            label: 'Adresse e-mail',
            placeholder: 'fatou.ndiaye@agence.fr',
            keyboardType: TextInputType.emailAddress,
            maxLength: 120,
            autofillHints: const [AutofillHints.email],
            validator: _validEmail,
          ),
        ),
        TextEntry(
          SheetField(
            key: 'first_name',
            label: 'Prénom',
            placeholder: 'Fatou',
            maxLength: _nameMax,
            validator: _required,
          ),
        ),
        TextEntry(
          SheetField(
            key: 'last_name',
            label: 'Nom',
            placeholder: 'Ndiaye',
            maxLength: _nameMax,
            validator: _required,
          ),
        ),
        ChoiceEntry(
          key: 'role',
          label: 'Rôle',
          initial: MemberRole.manager.wire,
          options: [
            for (final role in MemberRole.invitable) (role.wire, role.label),
          ],
        ),
        TextEntry(
          SheetField(
            key: 'message',
            label: 'Message (facultatif)',
            placeholder: 'Bienvenue dans l’équipe, voici votre accès.',
            maxLines: 3,
            maxLength: 500,
            validator: (value) => _optionalText(value, max: 500),
          ),
        ),
      ],
      submit: (context, values) async {
        final message = values['message']!.trim();
        final command = InviteCommand(
          email: values['email']!.trim().toLowerCase(),
          firstName: values['first_name']!.trim(),
          lastName: values['last_name']!.trim(),
          role: MemberRole.parse(values['role']!),
          message: message.isEmpty ? null : message,
        );
        return _withOfferMessage(
          await guardedWrite<TeamMember>(
            context,
            () => viewModel.invite(command),
          ),
        );
      },
    );

Future<bool> showRoleSheet(
  BuildContext context,
  TeamViewModel viewModel,
  TeamMember member,
) => showTeamFormSheet(
  context,
  title: 'Rôle de ${member.fullName}',
  intro: 'Le nouveau rôle s’applique dès l’enregistrement.',
  entries: [
    ChoiceEntry(
      key: 'role',
      label: 'Rôle',
      initial: member.role.wire,
      options: [
        for (final role in MemberRole.invitable) (role.wire, role.label),
      ],
    ),
  ],
  submit: (context, values) => guardedWrite<TeamMember>(
    context,
    () => viewModel.changeRole(member, MemberRole.parse(values['role']!)),
  ),
);

Future<bool> showProfileSheet(
  BuildContext context,
  TeamViewModel viewModel,
  TeamMember self,
) => showTeamFormSheet(
  context,
  title: 'Mon profil dans l’agence',
  entries: [
    ChoiceEntry(
      key: 'civility',
      label: 'Civilité',
      initial: self.civility?.wire ?? _noCivility,
      options: [
        (_noCivility, 'Aucune'),
        for (final civility in Civility.values) (civility.wire, civility.label),
      ],
    ),
    TextEntry(
      SheetField(
        key: 'first_name',
        label: 'Prénom',
        placeholder: 'Awa',
        initial: self.firstName,
        maxLength: _nameMax,
        validator: _required,
      ),
    ),
    TextEntry(
      SheetField(
        key: 'last_name',
        label: 'Nom',
        placeholder: 'Diallo',
        initial: self.lastName,
        maxLength: _nameMax,
        validator: _required,
      ),
    ),
    TextEntry(
      SheetField(
        key: 'job_title',
        label: 'Poste',
        placeholder: 'Directrice d’agence',
        initial: self.jobTitle ?? '',
        maxLength: 120,
        validator: (value) => _optionalText(value, max: 120),
      ),
    ),
  ],
  submit: (context, values) {
    final job = values['job_title']!.trim();
    final command = ProfileCommand(
      firstName: values['first_name']!.trim(),
      lastName: values['last_name']!.trim(),
      civility: Civility.parse(
        values['civility'] == _noCivility ? null : values['civility'],
      ),
      jobTitle: job.isEmpty ? null : job,
    );
    return guardedWrite<TeamMember>(
      context,
      () => viewModel.updateProfile(command),
    );
  },
);
