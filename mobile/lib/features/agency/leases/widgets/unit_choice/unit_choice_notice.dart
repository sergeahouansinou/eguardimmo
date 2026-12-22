import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';
import '../list/lease_icons.dart';

/// Bloc d'un bien sans logement libre : verrou (complet) ou alerte (aucun
/// logement enregistré), explication et accès aux logements du bien.
class const UnitChoiceNotice({
  super.key,
  required final String title,
  required final String message,
  required final String actionLabel,
  required final VoidCallback onAction,
  final bool alert = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = alert ? KitColors.error : KitColors.text;
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 6,
            children: [
              Icon(
                alert ? KitIcons.warning : LeaseIcons.lock,
                size: 14,
                color: color,
              ),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          Text(
            message,
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: KitColors.muted,
            ),
          ),
          Semantics(
            button: true,
            label: actionLabel,
            excludeSemantics: true,
            child: InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 44,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 8,
                  children: [
                    Icon(LeaseIcons.units, size: 16, color: color),
                    Flexible(
                      child: Text(
                        actionLabel,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 18 / 14,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
