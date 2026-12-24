import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Ligne `.t3` « pastille de lieu · ville · hôte » des cartes de réservation
/// et de visite.
class const HistoryPlaceLine({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 3,
      children: [
        const ExcludeSemantics(
          child: Icon(
            PlancheIcons.locationFill,
            size: 12,
            color: PlancheColors.muted,
          ),
        ),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PlancheText.t3,
          ),
        ),
      ],
    );
  }
}
