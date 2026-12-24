import 'package:flutter/material.dart';

import '../../kit/kit_style.dart';

class const ReservationFact(
  final String label,
  final String value, {
  final bool bold = false,
}) {}

/// Lignes clé-valeur (.kvr) dont certaines sont en gras, filet entre deux lignes.
class const ReservationFacts({
  super.key,
  required final List<ReservationFact> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < rows.length; i++)
        _line(rows[i], last: i == rows.length - 1),
    ],
  );

  Widget _line(ReservationFact fact, {required bool last}) => Semantics(
    container: true,
    label: '${fact.label} : ${fact.value}',
    excludeSemantics: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: KitColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 8,
          children: [
            Flexible(
              flex: 5,
              child: Text(
                fact.label,
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontWeight: fact.bold ? FontWeight.w700 : FontWeight.w400,
                  color: KitColors.muted,
                ),
              ),
            ),
            Flexible(
              flex: 6,
              child: Text(
                fact.value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontWeight: fact.bold ? FontWeight.w700 : FontWeight.w600,
                  color: KitColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
