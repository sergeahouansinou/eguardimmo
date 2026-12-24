import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Deux champs côte à côte `.g2` d'un formulaire groupé : libellé de 11 px
/// au-dessus, séparateur vertical entre les deux colonnes.
class const PairField({
  super.key,
  required final PairCell left,
  required final PairCell right,
  final List<int> flex = const [1, 1],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: flex[0], child: left),
        Expanded(
          flex: flex[1],
          child: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: PlancheColors.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: right,
            ),
          ),
        ),
      ],
    );
  }
}

class const PairCell({
  super.key,
  required final String label,
  required final String placeholder,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  final bool isRequired = false,
  final bool invalid = false,
  final int? maxLength,
  final TextInputType? keyboardType,
  final TextCapitalization textCapitalization = TextCapitalization.none,
  final Iterable<String>? autofillHints,
  final List<TextInputFormatter>? inputFormatters,
}) extends StatelessWidget {
  static const _label = TextStyle(
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w500,
    color: PlancheColors.muted,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              style: _label,
              children: [
                if (isRequired)
                  const TextSpan(
                    text: '\u00a0*',
                    style: TextStyle(color: PlancheColors.error),
                  ),
              ],
            ),
            semanticsLabel: isRequired ? '$label, obligatoire' : label,
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 26),
            alignment: Alignment.centerLeft,
            foregroundDecoration: invalid
                ? const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: PlancheColors.error, width: 2),
                    ),
                  )
                : null,
            child: Semantics(
              label: label,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                maxLength: maxLength,
                keyboardType: keyboardType,
                textCapitalization: textCapitalization,
                autofillHints: autofillHints,
                inputFormatters: inputFormatters,
                textInputAction: TextInputAction.next,
                style: PlancheText.input,
                cursorColor: PlancheColors.accent,
                decoration: InputDecoration(
                  isCollapsed: true,
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(vertical: 3),
                  hintText: placeholder,
                  hintStyle: PlancheText.input.copyWith(
                    color: PlancheColors.muted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
