import 'package:flutter/material.dart';

import '../../kit/kit_fields.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';

class const ReasonField({
  super.key,
  required final List<String> reasons,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  Future<void> _pick(BuildContext context) async {
    final picked = await showKitSheet<int>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitSheetTitle('Motif'),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (var i = 0; i < reasons.length; i++)
                    KitSheetOption(
                      label: reasons[i],
                      selected: i == selected,
                      onTap: () => Navigator.of(sheet).pop(i),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) => KitPickField(
    value: reasons[selected],
    placeholder: 'Choisir un motif',
    trailing: KitIcons.chevronDown,
    semanticLabel: 'Motif',
    onTap: () => _pick(context),
  );
}
