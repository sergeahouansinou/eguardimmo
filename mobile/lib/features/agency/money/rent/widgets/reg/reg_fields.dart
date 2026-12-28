import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/date_wheel.dart';
import 'reg_parts.dart';
import 'reg_style.dart';

class const RegFieldGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class const FieldLabel({
  super.key,
  required final String text,
  final bool required = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: text,
      children: [
        if (required)
          TextSpan(
            text: '\u00a0*',
            style: TextStyle(color: context.palette.onDangerSoft),
          ),
      ],
    ),
    style: RegText.label(context),
  );
}

class const RegInputRow({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Row(
            spacing: 8,
            children: [
              SizedBox(
                width: 122,
                child: FieldLabel(text: label, required: required),
              ),
              Expanded(child: child),
            ],
          ),
        ),
        if (error case final message?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: RegError(text: message),
          ),
      ],
    ),
  );
}

class const RegStackedField({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        FieldLabel(text: label, required: required),
        child,
        if (error case final message?) RegError(text: message),
      ],
    ),
  );
}

class const RegTextInput({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  required final String semanticLabel,
  final TextInputType? keyboardType,
  final List<TextInputFormatter>? inputFormatters,
  final int? maxLength,
  final int maxLines = 1,
  final bool invalid = false,
  final ValueChanged<String>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: semanticLabel,
      textField: true,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLength: maxLength,
        maxLines: maxLines,
        minLines: maxLines,
        onChanged: onChanged,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          isCollapsed: true,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: InputBorder.none,
          enabledBorder: invalid
              ? UnderlineInputBorder(
                  borderSide: BorderSide(color: p.onDangerSoft, width: 2),
                )
              : InputBorder.none,
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(
              color: invalid ? p.onDangerSoft : p.primary,
              width: 2,
            ),
          ),
          hintStyle: TextStyle(color: p.textSubtle),
        ),
      ),
    );
  }
}

class const RegBoxedInput({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  required final String semanticLabel,
  final int maxLines = 3,
  final int? maxLength,
  final TextInputType? keyboardType,
  final bool invalid = false,
  final ValueChanged<String>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: semanticLabel,
      textField: true,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        minLines: maxLines,
        maxLength: maxLength,
        onChanged: onChanged,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          filled: true,
          fillColor: p.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: invalid ? p.onDangerSoft : p.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: invalid ? p.onDangerSoft : p.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: invalid ? p.onDangerSoft : p.primary),
          ),
          hintStyle: TextStyle(color: p.textSubtle),
        ),
      ),
    );
  }
}

class const RegDateInput({
  super.key,
  required final DateTime? value,
  required final String semanticLabel,
  required final ValueChanged<DateTime> onChanged,
  required final DateTime lastDate,
  final DateTime? firstDate,
  final String placeholder = 'Choisir une date',
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = value == null ? placeholder : Formatters.dateLong(value!);
    return Semantics(
      button: true,
      label: '$semanticLabel : $text',
      excludeSemantics: true,
      child: InkWell(
        onTap: () async {
          final picked = await showWheelDate(
            context: context,
            initialDate: value ?? lastDate,
            firstDate: firstDate ?? DateTime(2000),
            lastDate: lastDate,
          );
          if (picked != null) onChanged(picked);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              style: TextStyle(
                fontSize: 15,
                color: value == null
                    ? p.textSubtle
                    : (invalid ? p.onDangerSoft : p.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const RegSwitchRow({
  super.key,
  required final String title,
  required final String subtitle,
  required final bool value,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: RegText.strong(context)),
              Text(subtitle, style: RegText.tertiary(context)),
            ],
          ),
        ),
        Semantics(
          label: title,
          child: Switch(value: value, onChanged: onChanged),
        ),
      ],
    ),
  );
}

class const RegDateBox({
  super.key,
  required final DateTime? value,
  required final String semanticLabel,
  required final ValueChanged<DateTime> onChanged,
  required final DateTime lastDate,
  final DateTime? firstDate,
  final String placeholder = 'jj/mm/aaaa',
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: invalid ? p.onDangerSoft : p.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: RegDateInput(
          value: value,
          semanticLabel: semanticLabel,
          invalid: invalid,
          placeholder: placeholder,
          firstDate: firstDate,
          lastDate: lastDate,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
