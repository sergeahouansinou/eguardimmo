import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../kit/kit_style.dart';

class const _Upper() extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}

/// Une ligne de correspondance : libellé du champ et lettre de sa colonne.
class const ImportColumnRow({
  super.key,
  required final String label,
  required final TextEditingController controller,
  required final String semanticLabel,
  required final ValueChanged<String> onChanged,
  final bool required = false,
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 46),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: label,
                children: [
                  if (required)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(color: KitColors.error),
                    ),
                ],
              ),
              style: KitText.title.copyWith(fontSize: 13, height: 18 / 13),
            ),
          ),
          Semantics(
            label: semanticLabel,
            textField: true,
            child: Container(
              width: 64,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: KitColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: invalid ? KitColors.error : KitColors.border,
                ),
              ),
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                maxLength: 1,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z]')),
                  _Upper(),
                ],
                cursorColor: KitColors.accent,
                style: KitText.body,
                decoration: const InputDecoration(
                  counterText: '',
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
