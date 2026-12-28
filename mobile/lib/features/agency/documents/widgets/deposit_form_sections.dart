import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../forms/select_field.dart';
import '../models/document_kinds.dart';
import '../models/subject_option.dart';

class const FieldLabel({
  super.key,
  required final String text,
  final String? hint,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xxs,
      children: [
        Text(text, style: theme.textTheme.labelLarge),
        if (hint case final hint?)
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
      ],
    );
  }
}

class const FieldError({super.key, required final String? message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: InlineMessage(message: message!),
        );
}

class const KindSection({
  super.key,
  required final LibraryKind selected,
  required final ValueChanged<LibraryKind> onSelected,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SelectField<LibraryKind>(
    label: 'Nature du document',
    options: [
      for (final kind in LibraryKind.values)
        SelectOption(value: kind, label: kind.label),
    ],
    value: selected,
    errorText: error,
    onChanged: (kind) {
      if (kind != null) onSelected(kind);
    },
  );
}

/// Rattachement : imposé par la nature (mandat, bail) ou facultatif. Le
/// type se choisit d'abord, puis l'objet par recherche.
class const SubjectSection({
  super.key,
  required final LibraryKind kind,
  required final SubjectOption? subject,
  required final ValueChanged<SubjectType?> onPickType,
  required final VoidCallback onClear,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final required = kind.requiredSubject;
    final theme = Theme.of(context);
    final current = subject;
    final types = [
      SubjectType.organization,
      SubjectType.unit,
      SubjectType.party,
      SubjectType.lease,
      SubjectType.mandate,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        FieldLabel(
          text: required == null
              ? 'Rattachement (facultatif)'
              : 'Rattachement (obligatoire)',
          hint: required == null
              ? 'Le dossier où retrouver cette pièce.'
              : 'Cette nature se rattache à ${required == SubjectType.lease ? 'un bail' : 'un mandat'}.',
        ),
        if (required == null)
          SelectField<SubjectType>(
            label: 'Type de rattachement',
            options: [
              for (final type in types)
                SelectOption(
                  value: type,
                  label: type == SubjectType.organization
                      ? 'Toute l’agence'
                      : type.label,
                ),
            ],
            value: current?.type,
            onChanged: onPickType,
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => onPickType(required),
              icon: const Icon(Icons.search_rounded, size: AppSpacing.icon),
              label: Text(
                current == null
                    ? 'Choisir ${required == SubjectType.lease ? 'le bail' : 'le mandat'}'
                    : 'Changer',
              ),
            ),
          ),
        if (current != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  '${current.type.label} · ${current.label}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (required == null)
                TextButton(onPressed: onClear, child: const Text('Retirer')),
            ],
          ),
        FieldError(message: error),
      ],
    );
  }
}

class const RetentionSection({
  super.key,
  required final DateTime? until,
  required final VoidCallback onPick,
  required final VoidCallback onClear,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final date = until;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        const FieldLabel(
          text: 'Durée de conservation (facultatif)',
          hint: 'Le document ne pourra pas être purgé avant cette date.',
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            Text(
              date == null
                  ? 'Aucune durée fixée'
                  : 'Jusqu’au ${Formatters.dateLong(date)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: onPick,
              child: Text(date == null ? 'Choisir une date' : 'Modifier'),
            ),
            if (date != null)
              TextButton(onPressed: onClear, child: const Text('Retirer')),
          ],
        ),
        FieldError(message: error),
      ],
    );
  }
}
