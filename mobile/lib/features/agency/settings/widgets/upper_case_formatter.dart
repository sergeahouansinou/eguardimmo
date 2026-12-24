import 'package:flutter/services.dart';

/// Met la saisie en majuscules (IBAN, BIC, forme juridique) sans déplacer le curseur.
class const UpperCaseFormatter() extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
