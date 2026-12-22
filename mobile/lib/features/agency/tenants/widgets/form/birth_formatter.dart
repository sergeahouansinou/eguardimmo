import 'package:flutter/services.dart';

/// Saisie « jj/mm/aaaa » : chiffres seuls, barres insérées au fil de la frappe.
class BirthDateFormatter() extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final kept = digits.length > 8 ? digits.substring(0, 8) : digits;
    final out = StringBuffer();
    for (var i = 0; i < kept.length; i++) {
      if (i == 2 || i == 4) out.write('/');
      out.write(kept[i]);
    }
    final text = out.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
