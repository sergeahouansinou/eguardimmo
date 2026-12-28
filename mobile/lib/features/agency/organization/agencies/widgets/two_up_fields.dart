import 'package:flutter/material.dart';

import '../../../org_ui/ag_style.dart';

/// Deux champs côte à côte d'un groupe (`.row>.fld`) : libellé de 11 px au
/// dessus, filet vertical entre les deux.
class const TwoUpFields({
  super.key,
  required final UpField first,
  required final UpField second,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _UpCell(field: first)),
          VerticalDivider(width: 1, thickness: 1, color: AgC.line),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: _UpCell(field: second),
            ),
          ),
        ],
      ),
    );
  }
}

class const UpField({
  required final String label,
  required final String placeholder,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  final String? error,
  final int maxLength = 60,
  final Key? fieldKey,
}) {}

class const _UpCell({required final UpField field}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final invalid = field.error != null;
    final line = invalid ? AgC.error : AgC.accent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text.rich(
            TextSpan(
              text: field.label,
              children: [
                TextSpan(
                  text: '\u00a0*',
                  style: TextStyle(color: AgC.error),
                ),
              ],
            ),
            style: TextStyle(
              fontSize: 11,
              height: 14 / 11,
              fontWeight: FontWeight.w500,
              color: AgC.muted,
            ),
          ),
          Semantics(
            label: field.label,
            textField: true,
            child: TextField(
              key: field.fieldKey,
              controller: field.controller,
              onChanged: field.onChanged,
              maxLength: field.maxLength,
              textCapitalization: TextCapitalization.words,
              cursorColor: AgC.accent,
              style: AgText.input,
              decoration: InputDecoration(
                isDense: true,
                counterText: '',
                hintText: field.placeholder,
                hintStyle: TextStyle(fontSize: 15, color: AgC.muted),
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                filled: false,
                border: invalid
                    ? UnderlineInputBorder(
                        borderSide: BorderSide(color: line, width: 2),
                      )
                    : InputBorder.none,
                enabledBorder: invalid
                    ? UnderlineInputBorder(
                        borderSide: BorderSide(color: line, width: 2),
                      )
                    : InputBorder.none,
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: line, width: 2),
                ),
              ),
            ),
          ),
          if (field.error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(error, style: AgText.error),
            ),
        ],
      ),
    );
  }
}
