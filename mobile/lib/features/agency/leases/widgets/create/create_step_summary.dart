import 'package:flutter/material.dart';

import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_availability.dart';
import '../../models/lease_create_form.dart';
import 'create_atoms.dart';

class const CreateStepSummary({
  super.key,
  required final LeaseCreateForm form,
  required final UnitAvailability availability,
  required final VoidCallback onRecheck,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      KitCard(framed: true, children: [KitFacts(rows: form.summary())]),
      const KitSection(title: 'Contrôles avant création'),
      KitRegister(
        children: [
          for (final check in form.checks(availability))
            _CheckRow(
              check: check,
              checking:
                  availability.phase == AvailabilityPhase.checking &&
                  check.state == CheckState.pending,
              onRecheck: onRecheck,
            ),
        ],
      ),
      const KitNote(
        icon: CreateIcons.info,
        text:
            'Le bail est créé en brouillon. Il devient actif à sa signature, '
            'après validation du propriétaire.',
      ),
    ],
  );
}

class const _CheckRow({
  required final CreationCheck check,
  required final bool checking,
  required final VoidCallback onRecheck,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (icon, color, status) = switch (check.state) {
      CheckState.ok => (CreateIcons.ok, KitColors.okDark, 'conforme'),
      CheckState.ko => (CreateIcons.ko, KitColors.error, 'à corriger'),
      CheckState.pending => (
        KitIcons.warning,
        KitColors.muted,
        checking ? 'vérification en cours' : 'non vérifié',
      ),
    };
    return Semantics(
      container: true,
      label: '${check.label} : $status',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            spacing: 10,
            children: [
              if (checking)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, size: 18, color: color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      check.label,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        color: KitColors.text,
                      ),
                    ),
                    if (check.detail != null)
                      Text(
                        check.detail!,
                        style: KitText.tiny.copyWith(
                          color: check.state == CheckState.ko
                              ? KitColors.error
                              : KitColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (check.state == CheckState.pending && !checking)
                CreateLink(
                  label: 'Revérifier',
                  onTap: onRecheck,
                  style: KitText.link.copyWith(fontSize: 13),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
