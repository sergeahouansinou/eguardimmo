import 'package:flutter/material.dart';

import '../../models/agency.dart';
import '../home/home_style.dart';
import '../public/public_register.dart';
import '../public/public_style.dart';

/// « Informations légales » : dénomination, SIREN et carte professionnelle,
/// seulement ceux que l'agence a renseignés.
class const AgencyLegalSection({super.key, required final AgencyDetail agency})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Dénomination', agency.legalName),
      ('SIREN', agency.formattedSiren),
      ('Carte professionnelle', agency.professionalCard),
    ];
    final present = [
      for (final (label, value) in rows)
        if (value != null) (label, value),
    ];
    if (present.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PublicLayout.gutter,
        14,
        PublicLayout.gutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          const PublicSectionTitle(title: 'Informations légales'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              children: [
                for (final (index, (label, value)) in present.indexed)
                  _Row(
                    label: label,
                    value: value,
                    last: index == present.length - 1,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _Row({
  required final String label,
  required final String value,
  required final bool last,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label : $value',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: PublicColors.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: LayoutBuilder(
            builder: (context, box) => Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 8,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .45),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      color: HomeColors.muted,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.text,
                    ),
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
