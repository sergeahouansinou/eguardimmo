import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../forms/field_errors.dart';
import '../../forms/toggle_field.dart';
import '../models/unit_characteristics.dart';
import 'characteristics_controller.dart';

class const CharacteristicsEditor({
  super.key,
  required final CharacteristicsController controller,
  required final UnitSense? sense,
  required final FieldErrors errors,
  final Map<String, String> localErrors = const {},
}) extends StatelessWidget {
  static String errorKey(String key) => 'characteristics.$key';

  @override
  Widget build(BuildContext context) {
    final specs = UnitCharacteristics.of(sense);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          for (final spec in specs)
            switch (spec.kind) {
              CharacteristicKind.boolean => ToggleField(
                label: spec.label,
                value: controller.flagOf(spec.key),
                onChanged: (flag) => controller.setFlag(spec.key, flag),
              ),
              CharacteristicKind.integer ||
              CharacteristicKind.text => AppTextField(
                label: spec.label,
                placeholder: spec.kind == CharacteristicKind.integer
                    ? '${spec.min} à ${spec.max}'
                    : spec.label,
                controller: controller.textOf(spec.key),
                errorText:
                    localErrors[spec.key] ?? errors.of(errorKey(spec.key)),
                keyboardType: spec.kind == CharacteristicKind.integer
                    ? TextInputType.number
                    : TextInputType.text,
                maxLength: spec.kind == CharacteristicKind.text
                    ? spec.maxLength
                    : null,
              ),
            },
        ],
      ),
    );
  }
}
