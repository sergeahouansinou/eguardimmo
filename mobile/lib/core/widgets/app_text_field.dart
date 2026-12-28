import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_spacing.dart';

class const AppTextField({
  super.key,
  required final String label,
  required final String placeholder,
  required final TextEditingController controller,
  final String? Function(String?)? validator,
  final TextInputType? keyboardType,
  final bool obscureText = false,
  final Iterable<String>? autofillHints,
  final TextInputAction? textInputAction,
  final int maxLines = 1,
  final int? maxLength,
  final Widget? suffix,
  final String? errorText,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final bool enabled = true,
  final List<TextInputFormatter>? inputFormatters,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: controller,
          validator: validator,
          forceErrorText: errorText,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          enabled: enabled,
          keyboardType: keyboardType,
          obscureText: obscureText,
          autofillHints: autofillHints,
          textInputAction: textInputAction,
          maxLines: obscureText ? 1 : maxLines,
          maxLength: maxLength,
          inputFormatters: inputFormatters,
          buildCounter: _nearLimit,
          decoration: InputDecoration(
            hintText: placeholder,
            suffixIcon: suffix,
            errorText: errorText,
          ),
        ),
      ],
    );
  }

  static Widget? _nearLimit(
    BuildContext context, {
    required int currentLength,
    required int? maxLength,
    required bool isFocused,
  }) => maxLength != null && currentLength >= maxLength * 0.8
      ? Text(
          '$currentLength/$maxLength',
          style: Theme.of(context).textTheme.bodySmall,
        )
      : null;
}
