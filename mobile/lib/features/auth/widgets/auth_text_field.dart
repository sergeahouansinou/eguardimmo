import 'package:flutter/material.dart';

import 'auth_blocks.dart';
import 'auth_style.dart';

class const AuthTextField({
  super.key,
  required final String label,
  required final String placeholder,
  required final TextEditingController controller,
  required final IconData icon,
  final String? errorText,
  final bool password = false,
  final TextInputType? keyboardType,
  final Iterable<String>? autofillHints,
  final TextInputAction? textInputAction,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final String? hint,
  final bool autocorrect = true,
}) extends StatefulWidget {
  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState() extends State<AuthTextField> {
  final _focus = FocusNode();
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final invalid = widget.errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthFieldLabel(widget.label),
        const SizedBox(height: 4),
        SizedBox(
          height: 44,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AuthColors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: invalid
                          ? AuthColors.error
                          : (_focus.hasFocus
                                ? AuthColors.accent
                                : AuthColors.control),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 11,
                top: 11,
                child: ExcludeSemantics(
                  child: Icon(widget.icon, size: 18, color: AuthColors.muted),
                ),
              ),
              Positioned.fill(
                child: Center(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    obscureText: widget.password && !_visible,
                    keyboardType: widget.keyboardType,
                    autofillHints: widget.autofillHints,
                    textInputAction: widget.textInputAction,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    autocorrect: widget.autocorrect,
                    enableSuggestions: widget.autocorrect,
                    cursorColor: AuthColors.accent,
                    style: AuthText.input,
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: widget.placeholder,
                      hintStyle: AuthText.placeholder,
                      contentPadding: EdgeInsets.fromLTRB(
                        38,
                        0,
                        widget.password ? 44 : 12,
                        3.5,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.password)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Semantics(
                    button: true,
                    label: _visible
                        ? 'Masquer le mot de passe'
                        : 'Afficher le mot de passe',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _visible = !_visible),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: Icon(
                            _visible ? AuthIcons.eyeOff : AuthIcons.eye,
                            size: 20,
                            color: AuthColors.text2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.errorText != null) AuthFieldError(widget.errorText!),
        if (widget.hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(widget.hint!, style: AuthText.hint),
          ),
      ],
    );
  }
}
