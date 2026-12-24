import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';

class const HomeActivity({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) {}

/// Trois accès rapides côte à côte : relevés, virements, fiscalité.
class const HomeActivities({super.key, required final List<HomeActivity> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        for (final item in items)
          Expanded(
            child: Semantics(
              button: true,
              label: item.label,
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: item.onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 82),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 14,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(item.icon, size: 24, color: HomeColors.accent),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 20 / 12,
                            fontWeight: FontWeight.w600,
                            color: HomeColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
