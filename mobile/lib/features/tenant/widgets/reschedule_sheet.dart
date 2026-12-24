import 'package:flutter/material.dart';

import '../../sebook/widgets/home/home_sheet.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_fields.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';
import 'request_visit_card.dart';

typedef RescheduleChoice = ({DateTime day, String slot});

const _slots = [
  ('morning', 'Matin'),
  ('afternoon', 'Après-midi'),
  ('evening', 'Fin de journée'),
];

/// « Demander un autre créneau » : le serveur attend un jour futur et un
/// créneau, donc la date se choisit dans un calendrier.
Future<RescheduleChoice?> showRescheduleSheet(
  BuildContext context, {
  required RequestVisit visit,
}) => showHomeSheet<RescheduleChoice>(
  context,
  builder: (_) => _Sheet(visit: visit),
);

class const _Sheet({required final RequestVisit visit}) extends StatefulWidget {
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState() extends State<_Sheet> {
  DateTime? _day;
  String _slot = _slots.first.$1;
  bool _shown = false;

  Future<void> _pick() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      locale: const Locale('fr', 'FR'),
      initialDate: _day ?? today.add(const Duration(days: 1)),
      firstDate: today.add(const Duration(days: 1)),
      lastDate: today.add(const Duration(days: 180)),
      helpText: 'Date souhaitée',
    );
    if (picked != null) setState(() => _day = picked);
  }

  void _send() {
    final day = _day;
    if (day == null) {
      setState(() => _shown = true);
      return;
    }
    Navigator.of(context).pop<RescheduleChoice>((day: day, slot: _slot));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Demander un autre créneau',
              style: SpText.strong.copyWith(fontSize: 15, height: 20 / 15),
            ),
          ),
          Text(
            'Rendez-vous actuel : ${visitDay(widget.visit.scheduledOn)}.',
            style: SpText.support,
          ),
          SpFieldSet(
            children: [
              SpField(
                label: 'Date souhaitée',
                required: true,
                error: _shown && _day == null ? 'Indiquez une date.' : null,
                child: SpSelectField(
                  value: _day == null ? 'Choisir une date' : visitDay(_day!),
                  icon: SpIcons.calendar,
                  semanticLabel: 'Date souhaitée',
                  onTap: _pick,
                ),
              ),
              SpField(
                label: 'Créneau',
                child: SpSegments<String>(
                  label: 'Créneau',
                  selected: _slot,
                  onSelected: (v) => setState(() => _slot = v),
                  options: _slots,
                ),
              ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: SpButton(
                  label: 'Annuler',
                  outline: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: SpButton(label: 'Envoyer', onPressed: _send),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
