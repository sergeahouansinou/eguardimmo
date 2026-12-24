import 'package:flutter/material.dart';

import '../../../core/models/money.dart';
import '../../spaces/widgets/space_style.dart';
import 'owner_text.dart';

/// Prochain virement : pastille de date, montant en préparation et agence.
class const HomePayoutCard({
  super.key,
  required final Money net,
  required final String agencyName,
  required final VoidCallback onTap,
  final DateTime? date,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final day = date;
    return Semantics(
      button: true,
      label: 'Prochain virement ${net.text}',
      excludeSemantics: true,
      child: Material(
        color: HomeColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: HomeColors.control),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                _DateTile(date: day),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${net.text} · en préparation',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpText.strong,
                      ),
                      Text(
                        agencyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpText.support,
                      ),
                    ],
                  ),
                ),
                const Icon(SpIcons.chevron, size: 16, color: HomeColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _DateTile({final DateTime? date}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final day = date;
    return Container(
      width: 48,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: HomeColors.accentTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: day == null
          ? const Icon(SpIcons.transfer, size: 22, color: HomeColors.accentDark)
          : Column(
              children: [
                Text(
                  '${day.day}',
                  style: const TextStyle(
                    fontSize: 18,
                    height: 22 / 18,
                    fontWeight: FontWeight.w800,
                    color: HomeColors.accentDark,
                  ),
                ),
                Text(
                  shortMonth(day).toLowerCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    height: 14 / 11,
                    color: HomeColors.accentDark,
                  ),
                ),
              ],
            ),
    );
  }
}
