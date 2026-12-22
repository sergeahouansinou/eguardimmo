import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_overview.dart';
import 'mandate_timeline.dart';

List<MandateTimelineEntry> versionEntries(MandateDetail detail) {
  var amendments = 0;
  final entries = <MandateTimelineEntry>[];
  for (final terms in detail.termsHistory) {
    final initial = terms.reason == TermReason.initial;
    if (!initial) amendments++;
    final end = terms.validTo;
    entries.add((
      title:
          '${initial ? 'Version initiale' : 'Avenant n°$amendments'} · ${MandateText.commission(terms)}',
      detail:
          'Du ${MandateText.day(terms.validFrom)}${end == null ? ' · en vigueur' : ' au ${MandateText.day(end)}'} · minimum ${terms.feeMinimum.text}',
      grey: end != null,
    ));
  }
  return entries.reversed.toList();
}

List<MandateTimelineEntry> eventEntries(MandateOverview overview) => [
  for (final event in overview.history)
    (
      title: event.type.label,
      detail: [
        MandateText.day(event.date),
        if (event.amount case final amount?) amount.text,
        if (event.batchNumber case final batch?) 'Lot $batch',
      ].join(' · '),
      grey:
          event.type == MandateEventType.end ||
          event.type == MandateEventType.unitEnded ||
          event.type == MandateEventType.noticeGiven,
    ),
];

List<Widget> historyChildren(
  MandateDetail detail, {
  required LoadState<MandateOverview> overview,
  required VoidCallback onRetry,
}) {
  final versions = versionEntries(detail);
  final data = overview.dataOrNull;
  final events = data == null
      ? const <MandateTimelineEntry>[]
      : eventEntries(data);
  return [
    const KitSection(title: 'Versions des conditions'),
    if (versions.isEmpty)
      const Text('Aucune version de conditions.', style: KitText.sub)
    else
      MandateTimeline(entries: versions),
    const KitSection(title: 'Événements'),
    if (data == null && overview is Failed<MandateOverview>)
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(overview.message, style: KitText.error),
          KitTextButton(label: 'Réessayer', onPressed: onRetry),
        ],
      )
    else if (data == null)
      const Text('Chargement des événements…', style: KitText.sub)
    else if (events.isEmpty)
      const Text('Aucun fait enregistré pour ce mandat.', style: KitText.sub)
    else
      MandateTimeline(entries: events),
  ];
}
