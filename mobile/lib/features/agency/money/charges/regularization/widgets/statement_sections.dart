import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../models/statement.dart';

class const StatementFiles({
  super.key,
  required final Statement statement,
  required final bool canShare,
  required final bool busy,
  required final void Function(StatementFile file, bool visible) onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (statement.files.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Justificatifs'),
        RuledGroup(
          children: [
            for (final file in statement.files)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(file.label),
                  subtitle: Text(
                    file.tenantVisible
                        ? file.visibleUntil == null
                              ? 'Visible du locataire'
                              : 'Visible du locataire jusqu’au ${Formatters.dateLong(file.visibleUntil!)}'
                        : 'Non visible du locataire',
                  ),
                  value: file.tenantVisible,
                  onChanged: canShare && !busy
                      ? (value) => onToggle(file, value)
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
