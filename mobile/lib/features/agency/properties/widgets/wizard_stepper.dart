import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../models/wizard_form.dart';

/// Pastilles numérotées de l'assistant ; une étape faite affiche une coche et
/// se rouvre au toucher.
class const WizardStepper({
  super.key,
  required final List<WizardStep> steps,
  required final int current,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Étape ${current + 1} sur ${steps.length}',
    child: Row(
      children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: _Dot(
              step: steps[i],
              number: i + 1,
              done: i < current,
              active: i == current,
              onTap: i < current ? () => onSelected(i) : null,
            ),
          ),
      ],
    ),
  );
}

class const _Dot({
  required final WizardStep step,
  required final int number,
  required final bool done,
  required final bool active,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final filled = done || active;
    return Semantics(
      button: onTap != null,
      selected: active,
      label: '${step.label}${done ? ', terminée' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            spacing: 4,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? AgColors.accentFill : AgColors.card,
                  border: Border.all(
                    color: filled ? AgColors.accent : AgColors.control,
                  ),
                ),
                child: done
                    ? const Icon(
                        AgIcons.check,
                        size: 16,
                        color: AgColors.onAccent,
                      )
                    : Text(
                        '$number',
                        style: AgText.of(
                          13,
                          16,
                          weight: FontWeight.w600,
                          color: active ? AgColors.onAccent : AgColors.muted,
                        ),
                      ),
              ),
              Text(
                step.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgText.of(
                  11,
                  14,
                  weight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? AgColors.text : AgColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
