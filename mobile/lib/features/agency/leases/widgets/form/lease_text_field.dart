import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_text_field.dart';

class const LeaseTextField({
  super.key,
  required final String label,
  required final String placeholder,
  required final String initial,
  required final ValueChanged<String> onChanged,
  final String? errorText,
  final TextInputType? keyboardType,
  final int maxLines = 1,
  final int? maxLength,
}) extends StatefulWidget {
  @override
  State<LeaseTextField> createState() => _LeaseTextFieldState();
}

class _LeaseTextFieldState() extends State<LeaseTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    label: widget.label,
    placeholder: widget.placeholder,
    controller: _controller,
    onChanged: widget.onChanged,
    errorText: widget.errorText,
    keyboardType: widget.keyboardType,
    maxLines: widget.maxLines,
    maxLength: widget.maxLength,
  );
}

TextInputType get decimalKeyboard =>
    const TextInputType.numberWithOptions(decimal: true);
