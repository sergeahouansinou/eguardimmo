import 'package:flutter/material.dart';

import '../../../../../core/widgets/date_wheel.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_style.dart';
import '../../../planning/models/date_input.dart';

/// Jour « jj/mm/aaaa » porté par [controller], choisi aux roulettes.
class const TenantDayField({
  super.key,
  required final String label,
  required final TextEditingController controller,
  required final DateTime firstDate,
  required final DateTime lastDate,
  required final VoidCallback onChanged,
  final DateTime? initialDate,
  final bool invalid = false,
  final bool enabled = true,
  final bool clearable = false,
}) extends StatelessWidget {
  static DateTime? _parse(String text) {
    final parts = text.split('/').map(int.tryParse).toList();
    if (parts.length != 3 || parts.contains(null)) return null;
    return DateTime(parts[2]!, parts[1]!, parts[0]!);
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await showWheelDate(
      context: context,
      helpText: label,
      initialDate: _parse(controller.text) ?? initialDate ?? lastDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null) return;
    controller.text = DateInput.format(picked);
    onChanged();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Row(
      children: [
        Expanded(
          child: KitPickField(
            value: controller.text,
            placeholder: 'jj/mm/aaaa',
            semanticLabel: label,
            invalid: invalid,
            onTap: enabled ? () => _pick(context) : null,
          ),
        ),
        if (clearable && enabled && controller.text.isNotEmpty)
          KitIconButton(
            icon: KitIcons.close,
            tooltip: 'Effacer : $label',
            onPressed: () {
              controller.clear();
              onChanged();
            },
          ),
      ],
    ),
  );
}
