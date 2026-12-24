import 'package:flutter/services.dart';

abstract final class WizardNumberFormatter() {
  static final decimal = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(RegExp(r'[0-9 ,.-]')),
  ];

  static final digits = <TextInputFormatter>[
    FilteringTextInputFormatter.digitsOnly,
  ];
}
