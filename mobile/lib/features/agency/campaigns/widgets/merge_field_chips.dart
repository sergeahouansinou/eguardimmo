import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/campaign.dart';

class const MergeFieldChips({
  super.key,
  required final CampaignAudience audience,
  required final TextEditingController controller,
}) extends StatelessWidget {
  static String token(String field) => '{{ $field }}';

  static void insert(TextEditingController controller, String field) {
    final text = controller.text;
    final selection = controller.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final inserted = token(field);
    controller.value = TextEditingValue(
      text: text.replaceRange(start, end, inserted),
      selection: TextSelection.collapsed(offset: start + inserted.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Champs de fusion'),
        Text(
          'Touchez un champ pour l’insérer dans le message : il sera remplacé par la donnée de chaque destinataire.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.palette.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        ChoiceWrap(
          children: [
            for (final field in audience.mergeFields)
              AppChoiceChip(
                label: token(field),
                selected: false,
                onSelected: () => insert(controller, field),
              ),
          ],
        ),
      ],
    );
  }
}
