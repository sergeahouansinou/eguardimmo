import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../kit/kit_fields.dart';
import '../../../kit/kit_style.dart';

abstract final class CreateIcons() {
  static const lastLease = IconData(0xf402, fontFamily: 'AuthIcons');
  static const template = IconData(0xf638, fontFamily: 'AuthIcons');
  static const lead = IconData(0xf419, fontFamily: 'AuthIcons');
  static const info = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const ok = IconData(0xf3ff, fontFamily: 'AuthIcons');
  static const ko = IconData(0xf36e, fontFamily: 'AuthIcons');
  static const calendar = IconData(0xf5b0, fontFamily: 'AuthIcons');
}

/// Lien souligné de la maquette (.txt .ult), cible tactile de 40 px.
class const CreateLink({
  super.key,
  required final String label,
  required final VoidCallback? onTap,
  final IconData? icon,
  final String? semanticLabel,
  final TextStyle style = KitText.link,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel ?? label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (icon != null) Icon(icon, size: 18, color: style.color),
            Flexible(
              child: Text(
                label,
                style: style.copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Saisie reliée à une valeur du modèle : le contrôleur suit la valeur quand
/// elle change ailleurs (remplissage rapide, annulation).
class const CreateTextField({
  super.key,
  required final String value,
  required final ValueChanged<String> onChanged,
  final String? hint,
  final String? semanticLabel,
  final bool invalid = false,
  final TextInputType? keyboardType,
  final List<TextInputFormatter>? inputFormatters,
  final int maxLines = 1,
  final int? maxLength,
  final TextCapitalization capitalization = TextCapitalization.none,
  final Widget? suffix,
}) extends StatefulWidget {
  static final money = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(RegExp(r'[0-9 ,.]')),
  ];

  static final digits = <TextInputFormatter>[
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(3),
  ];

  @override
  State<CreateTextField> createState() => _CreateTextFieldState();
}

class _CreateTextFieldState() extends State<CreateTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(CreateTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KitTextField(
    controller: _controller,
    hint: widget.hint,
    semanticLabel: widget.semanticLabel,
    invalid: widget.invalid,
    keyboardType: widget.keyboardType,
    inputFormatters: widget.inputFormatters,
    onChanged: widget.onChanged,
    maxLines: widget.maxLines,
    maxLength: widget.maxLength,
    capitalization: widget.capitalization,
    suffix: widget.suffix,
  );
}

class const CreateSuffix(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(text, style: KitText.sub);
}

/// Ligne de choix à deux lignes d'un groupe de champs : valeur de 15 px,
/// sous-ligne de 12 px, chevron.
class const CreatePickRow({
  super.key,
  required final String placeholder,
  required final VoidCallback? onTap,
  required final String semanticLabel,
  final String? value,
  final String? subtitle,
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final filled = value != null && value!.isNotEmpty;
    return Semantics(
      button: true,
      label: filled ? '$semanticLabel : $value' : semanticLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: invalid ? KitColors.error : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          filled ? value! : placeholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KitText.body.copyWith(
                            color: filled ? KitColors.text : KitColors.muted,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.sub,
                          ),
                      ],
                    ),
                  ),
                  const Icon(
                    KitIcons.chevronDown,
                    size: 16,
                    color: KitColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
