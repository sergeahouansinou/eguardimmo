import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/timeline.dart';
import '../../../models/intervention_parts.dart';
import 'event_presentation.dart';

class const TimelineTab({
  super.key,
  required final List<InterventionEvent> events,
  final Widget? commentForm,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final entries = [
      for (final event in events.reversed)
        TimelineEntry(
          title: event.kind.label,
          meta:
              '${event.actor.label} · ${Formatters.dateTime(event.createdAt.toLocal())}${_audience(event)}',
          body: eventShowsText(event.kind) ? event.text : null,
          tone: eventTone(event.kind),
          icon: eventIcon(event.kind),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (commentForm != null) ...[
          commentForm!,
          const SizedBox(height: AppSpacing.section),
        ],
        const SectionLabel(title: 'Historique'),
        if (entries.isEmpty)
          Text(
            'Aucun évènement pour le moment.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          Timeline(entries: entries),
      ],
    );
  }

  static String _audience(InterventionEvent event) {
    final who = [
      if (event.visibleToTenant) 'locataire',
      if (event.visibleToOwner) 'propriétaire',
    ];
    return who.isEmpty ? '' : ' · visible : ${who.join(', ')}';
  }
}
