import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../../auth/models/auth_country.dart';
import 'country_flag.dart';

/// Ligne `.cu` de la maquette 34 : drapeau, nom, indicatif, devise et état.
class const CountryRow({
  super.key,
  required final AuthCountry country,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheTappable(
      onTap: onTap,
      selected: selected,
      minWidth: 0,
      minHeight: 56,
      fill: true,
      focusRadius: 0,
      semanticLabel: '${country.name}, ${country.currency}',
      builder: (context, pressed) => ColoredBox(
        color: selected
            ? const Color(0x121A6F84)
            : (pressed ? PlancheColors.pressed : Colors.transparent),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 14,
              children: [
                CountryFlag(code: country.code),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        country.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t1,
                      ),
                      Text(
                        'Indicatif ${country.dialCode}',
                        style: PlancheText.t3,
                      ),
                    ],
                  ),
                ),
                PlancheBadge(label: country.currency, tone: PlancheTone.ok),
                ExcludeSemantics(
                  child: Icon(
                    selected
                        ? PlancheIcons.checkmarkCircleFill
                        : PlancheIcons.circle,
                    size: 18,
                    color: selected
                        ? PlancheColors.accent
                        : PlancheColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
