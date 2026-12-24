import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Zone de texte multiligne au dessin des champs de la planche, avec un
/// focus pilotable (le bouton de dictée y place le curseur).
class const InspectionTextarea({
  super.key,
  required final TextEditingController controller,
  required final FocusNode focusNode,
  required final String hint,
  required final String semanticLabel,
  required final int maxLength,
  required final ValueChanged<String> onChanged,
  final int lines = 4,
}) extends StatelessWidget {
  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      keyboardType: TextInputType.multiline,
      minLines: lines,
      maxLines: lines,
      maxLength: maxLength,
      style: PlancheText.bodyInput,
      cursorColor: PlancheColors.accent,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: PlancheText.bodyInput.copyWith(color: PlancheColors.muted),
        counterText: '',
        isDense: true,
        filled: true,
        fillColor: PlancheColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        enabledBorder: _border(PlancheColors.border),
        border: _border(PlancheColors.border),
        focusedBorder: _border(PlancheColors.accent),
      ),
    ),
  );
}
