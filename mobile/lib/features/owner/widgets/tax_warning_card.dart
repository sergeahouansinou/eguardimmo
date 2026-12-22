import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';

/// « À vérifier » : les avertissements du calcul, tels que le serveur les écrit.
class const TaxWarningCard({super.key, required final List<String> messages})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RegGroup(
      children: [
        RegRow(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Semantics(
                header: true,
                child: Row(
                  spacing: 6,
                  children: [
                    const ExcludeSemantics(
                      child: Icon(
                        SpIcons.incident,
                        size: 16,
                        color: SpColors.warnDark,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        'À vérifier',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpText.row.copyWith(
                          height: 20 / 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final message in messages)
                Text(message, style: SpText.support),
            ],
          ),
        ),
      ],
    );
  }
}
