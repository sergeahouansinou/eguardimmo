import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/thread.dart';

/// Bandeau `.sj` : icône, « Objet », sujet en une ligne et rôle de la
/// contrepartie ; fil fermé ou restreint en dessous.
class const ThreadSubjectBanner({
  super.key,
  required final ThreadSummary summary,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final role = summary.counterpartRole;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        PlancheLayout.screenInset,
        4,
        PlancheLayout.screenInset,
        0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: PlancheColors.white,
        borderRadius: BorderRadius.circular(PlancheLayout.fieldRadius),
        border: Border.all(color: PlancheColors.box),
      ),
      child: Row(
        spacing: 10,
        children: [
          const ExcludeSemantics(
            child: Icon(
              PlancheIcons.docText,
              size: 16,
              color: PlancheColors.accent,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Objet', style: PlancheText.t3),
                Text(
                  summary.subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlancheText.t1.copyWith(fontSize: 13),
                ),
                if (summary.reference case final reference?)
                  Text(
                    reference,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t3,
                  ),
              ],
            ),
          ),
          if (summary.isClosed)
            const PlancheBadge(label: 'Fermée')
          else if (role != null)
            PlancheBadge(label: role, tone: PlancheTone.ok),
        ],
      ),
    );
  }
}
