import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_style.dart';

class const CodeCells({
  super.key,
  required final TextEditingController controller,
  required final String label,
  final int length = 6,
  final bool invalid = false,
  final ValueChanged<String>? onCompleted,
}) extends StatefulWidget {
  @override
  State<CodeCells> createState() => _CodeCellsState();
}

class _CodeCellsState() extends State<CodeCells> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return Semantics(
      label: widget.label,
      textField: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focus.requestFocus,
        child: SizedBox(
          height: 48,
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AuthColors.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: widget.invalid
                                ? AuthColors.error
                                : (_focus.hasFocus &&
                                      i ==
                                          text.length.clamp(
                                            0,
                                            widget.length - 1,
                                          ))
                                ? AuthColors.accent
                                : AuthColors.rule,
                          ),
                        ),
                        child: ExcludeSemantics(
                          child: Text(
                            i < text.length ? text[i] : '',
                            style: AuthText.cell,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    maxLength: widget.length,
                    enableInteractiveSelection: false,
                    showCursor: false,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(counterText: ''),
                    onChanged: (value) {
                      if (value.length == widget.length) {
                        widget.onCompleted?.call(value);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
