import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../../../../core/services/app_clock.dart';
import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/utils/formatters.dart';
import '../../../../../../../core/widgets/date_wheel.dart';
import 'fieldset.dart';

/// Saisie de texte sans cadre, soulignée au focus ou en erreur.
class const FieldTextInput({
  super.key,
  required final TextEditingController controller,
  required final String label,
  final String? hint,
  final bool invalid = false,
  final TextInputType? keyboardType,
  final List<TextInputFormatter>? inputFormatters,
  final ValueChanged<String>? onChanged,
  final int? maxLength,
  final double height = FormMetrics.inputHeight,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    UnderlineInputBorder line(Color color, double width) =>
        UnderlineInputBorder(
          borderSide: BorderSide(color: color, width: width),
        );
    return Semantics(
      label: label,
      textField: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            style: theme.bodyLarge,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: theme.bodyLarge?.copyWith(color: p.textSubtle),
              isDense: true,
              counterText: '',
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: line(invalid ? p.danger : Colors.transparent, 2),
              enabledBorder: line(invalid ? p.danger : Colors.transparent, 2),
              focusedBorder: line(invalid ? p.danger : p.primary, 2),
              errorBorder: line(p.danger, 2),
            ),
          ),
        ),
      ),
    );
  }
}

/// Choix d'un jour : ouvre le sélecteur du système, affiche « jj/mm/aaaa ».
class const FieldDateInput({
  super.key,
  required final String label,
  required final DateTime? value,
  required final ValueChanged<DateTime> onChanged,
  final bool invalid = false,
  final DateTime? firstDate,
  final DateTime? lastDate,
  final double height = FormMetrics.inputHeight,
}) extends StatelessWidget {
  static String format(DateTime date) =>
      DateFormat('dd/MM/yyyy', Formatters.locale).format(date);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final shown = value == null ? 'jj/mm/aaaa' : format(value!);
    return Semantics(
      button: true,
      label: '$label : ${value == null ? 'non renseignée' : shown}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () async {
          final now = context.read<AppClock>().now();
          final last = lastDate ?? DateTime(now.year + 2);
          final start = value ?? now;
          final picked = await showWheelDate(
            context: context,
            initialDate: start.isAfter(last) ? last : start,
            firstDate: firstDate ?? DateTime(2000),
            lastDate: last,
          );
          if (picked != null) onChanged(picked);
        },
        child: Container(
          height: height,
          alignment: Alignment.centerLeft,
          decoration: invalid
              ? BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.danger, width: 2)),
                )
              : null,
          child: Text(
            shown,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.bodyLarge?.copyWith(
              color: value == null ? p.textSubtle : null,
            ),
          ),
        ),
      ),
    );
  }
}
