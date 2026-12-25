import 'package:flutter/material.dart';

import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../kit/kit_style.dart';
import '../models/choice_property.dart';
import 'choice_icons.dart';

/// Ligne sélectionnable d'un bien (.pi) : vignette, titre, ville, disponibilité
/// et pastille ronde de sélection.
class const ChoicePropertyRow({
  super.key,
  required final ChoiceProperty property,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final free = property.isFull ? KitColors.muted : KitColors.okDark;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${property.title}, ${property.city}, ${property.freeLabel}, ${property.kind}, ${property.unitsLabel}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: selected
                ? EgBrightness.pick(
                    const Color(0xFFF1F6F7),
                    EgTokens.darkBgMuted,
                  )
                : null,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: KitColors.accent, width: 2)
                : null,
          ),
          child: Row(
            spacing: 10,
            children: [
              const _Thumb(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.title.copyWith(
                        fontSize: 13,
                        height: 18 / 13,
                      ),
                    ),
                    Row(
                      spacing: 4,
                      children: [
                        Icon(ChoiceIcons.pin, size: 12, color: KitColors.muted),
                        Expanded(
                          child: Text(
                            property.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.sub,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          property.freeLabel,
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w600,
                            color: free,
                          ),
                        ),
                        Text(
                          '${property.kind} · ${property.unitsLabel}',
                          style: KitText.tiny.copyWith(color: KitColors.text2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? KitColors.accentFill : null,
                  border: Border.all(
                    color: selected ? KitColors.accent : Colors.transparent,
                  ),
                ),
                child: selected
                    ? const Icon(
                        ChoiceIcons.check,
                        size: 13,
                        color: KitColors.onAccent,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Thumb() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            begin: const Alignment(-.35, -1),
            end: const Alignment(.35, 1),
            colors: [
              EgBrightness.pick(
                const Color(0xFFEDF5F7),
                EgTokens.darkActionSubtle,
              ),
              EgBrightness.pick(
                const Color(0xFFDCE9ED),
                EgTokens.darkBorderDefault,
              ),
            ],
          ),
        ),
        child: Icon(
          ChoiceIcons.house,
          size: 28,
          color: KitColors.accent.withValues(alpha: .75),
        ),
      ),
    );
  }
}
