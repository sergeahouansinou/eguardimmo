import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/planche/planche.dart';

final RegExp sixDigits = RegExp(r'^\d{6}$');

/// Champ « Code à 6 chiffres » : chiffres seulement, six au plus. Avec
/// [large], le style `.code` de la maquette (22/28 gras, centré).
class const CodeField({
  super.key,
  required final TextEditingController controller,
  required final String? error,
  required final ValueChanged<String> onChanged,
  final bool large = false,
  final ValueChanged<String>? onSubmitted,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheFieldGroup(
      children: [
        PlancheField(
          label: 'Code à 6 chiffres',
          placeholder: '000000',
          controller: controller,
          isRequired: true,
          error: error,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofillHints: const [AutofillHints.oneTimeCode],
          inputStyle: large
              ? PlancheText.input.copyWith(
                  fontSize: 22,
                  height: 28 / 22,
                  fontWeight: FontWeight.w700,
                )
              : null,
          textAlign: large ? TextAlign.center : TextAlign.start,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
        ),
      ],
    );
  }
}
