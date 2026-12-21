import 'package:flutter/material.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_message.dart';
import '../models/planning_lookups.dart';
import '../models/planning_member.dart';
import '../models/planning_parts.dart';
import 'picker_fields.dart';

/// Participants d'un événement : membres actifs de l'équipe et contacts.
/// 20 au plus, comme le serveur.
class const AttendeePicker({
  super.key,
  required final List<EventAttendee> attendees,
  required final PlanningLookups lookups,
  required final Map<String, String> contactNames,
  required final Future<List<PlanningContact>> Function(String query) search,
  required final ValueChanged<List<EventAttendee>> onChanged,
  required final void Function(PlanningContact contact) onContact,
  final Map<String, List<String>> errors = const {},
}) extends StatelessWidget {
  static const limit = 20;

  String _name(EventAttendee attendee) => attendee.userId != null
      ? lookups.byUser(attendee.userId)?.name ?? 'Membre'
      : contactNames[attendee.partyId] ?? 'Contact';

  Future<void> _addMember(BuildContext context) async {
    final taken = {for (final a in attendees) a.userId};
    final chosen = await showChoiceSheet<String>(
      context,
      title: 'Ajouter un membre',
      options: [
        for (final member in lookups.assignable)
          if (!taken.contains(member.userId))
            ChoiceOption(value: member.userId, label: member.name),
      ],
    );
    if (chosen?.value case final userId?) {
      onChanged([...attendees, EventAttendee(userId: userId)]);
    }
  }

  Future<void> _addContact(BuildContext context) async {
    final contact = await showContactSheet(context, search: search);
    if (contact == null) return;
    onContact(contact);
    if (attendees.any((a) => a.partyId == contact.id)) return;
    onChanged([...attendees, EventAttendee(partyId: contact.id)]);
  }

  @override
  Widget build(BuildContext context) {
    final full = attendees.length >= limit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Participants', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        if (attendees.isEmpty)
          Text(
            'Aucun participant.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.palette.textMuted),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final attendee in attendees)
                InputChip(
                  label: Text(_name(attendee)),
                  deleteButtonTooltipMessage: 'Retirer ${_name(attendee)}',
                  onDeleted: () => onChanged([
                    for (final a in attendees)
                      if (a != attendee) a,
                  ]),
                ),
            ],
          ),
        ServerFieldError(errors: errors, field: 'attendees'),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            AppButton(
              label: 'Ajouter un membre',
              style: AppButtonStyle.ghost,
              onPressed: full ? null : () => _addMember(context),
            ),
            AppButton(
              label: 'Ajouter un contact',
              style: AppButtonStyle.ghost,
              onPressed: full ? null : () => _addContact(context),
            ),
          ],
        ),
        if (full)
          Text(
            '$limit participants au plus.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}

Future<PlanningContact?> showContactSheet(
  BuildContext context, {
  required Future<List<PlanningContact>> Function(String query) search,
}) => showAppSheet<PlanningContact>(
  context,
  builder: (_) => _ContactSheet(search: search),
);

class const _ContactSheet({
  required final Future<List<PlanningContact>> Function(String query) search,
}) extends StatefulWidget {
  @override
  State<_ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState() extends State<_ContactSheet> {
  final _query = TextEditingController();
  List<PlanningContact>? _results;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await widget.search(_query.text);
      if (!mounted) return;
      setState(() => _results = results);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = ApiErrorText.of(error));
    } on FormatException {
      if (!mounted) return;
      setState(() => _error = 'Réponse illisible. Réessayez.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Ajouter un contact',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        AppTextField(
          label: 'Nom du contact',
          placeholder: 'Rechercher un contact',
          controller: _query,
          textInputAction: TextInputAction.search,
        ),
        AppButton(
          label: 'Rechercher',
          expanded: true,
          loading: _loading,
          onPressed: _search,
        ),
        if (_error case final message?) InlineMessage(message: message),
        if (results != null && results.isEmpty && _error == null)
          Text(
            'Aucun contact trouvé.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        if (results != null)
          for (final contact in results)
            InkWell(
              onTap: () => Navigator.of(context).pop(contact),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTapTarget,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(contact.name),
                ),
              ),
            ),
      ],
    );
  }
}
