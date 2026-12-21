import 'package:flutter/widgets.dart';

import '../../forms/number_input.dart';
import '../models/unit_characteristics.dart';

class CharacteristicsController(Map<String, Object?> initial)
    extends ChangeNotifier {
  final Map<String, TextEditingController> _texts = {};
  final Map<String, bool> _flags = {};

  this {
    for (final entry in initial.entries) {
      final value = entry.value;
      if (value is bool) {
        _flags[entry.key] = value;
      } else if (value != null) {
        _texts[entry.key] = TextEditingController(text: '$value');
      }
    }
  }

  TextEditingController textOf(String key) =>
      _texts.putIfAbsent(key, TextEditingController.new);

  bool flagOf(String key) => _flags[key] ?? false;

  void setFlag(String key, bool value) {
    _flags[key] = value;
    notifyListeners();
  }

  void clear() {
    for (final controller in _texts.values) {
      controller.clear();
    }
    _flags.clear();
    notifyListeners();
  }

  Map<String, Object?> body(List<CharacteristicSpec> specs) => {
    for (final spec in specs) spec.key: ?_value(spec),
  };

  Object? _value(CharacteristicSpec spec) {
    final text = _texts[spec.key]?.text.trim() ?? '';
    return switch (spec.kind) {
      CharacteristicKind.boolean => _flags[spec.key],
      CharacteristicKind.integer => NumberInput.integer(text),
      CharacteristicKind.text => text.isEmpty ? null : text,
    };
  }

  Map<String, String> problems(List<CharacteristicSpec> specs) => {
    for (final spec in specs) spec.key: ?_problem(spec),
  };

  String? _problem(CharacteristicSpec spec) {
    final text = _texts[spec.key]?.text.trim() ?? '';
    if (text.isEmpty) return null;
    return switch (spec.kind) {
      CharacteristicKind.integer => switch (NumberInput.integer(text)) {
        null => 'Saisissez un nombre entier.',
        final number when number < spec.min || number > spec.max =>
          'Entre ${spec.min} et ${spec.max}.',
        _ => null,
      },
      CharacteristicKind.text when text.length > spec.maxLength =>
        '${spec.maxLength} caractères maximum.',
      _ => null,
    };
  }

  @override
  void dispose() {
    for (final controller in _texts.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
