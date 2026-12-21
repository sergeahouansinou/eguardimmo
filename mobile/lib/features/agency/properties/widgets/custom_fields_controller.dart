import 'package:flutter/widgets.dart';

import '../../../../core/utils/formatters.dart';
import '../../forms/number_input.dart';
import '../models/catalog_models.dart';

class CustomFieldsController(
  final List<CustomFieldDefinition> definitions, {
  required Map<String, Object?> initial,
  required final String currency,
}) extends ChangeNotifier {
  final Map<String, TextEditingController> _texts = {};
  final Map<String, Object?> _values = {};
  final Map<String, String> _moneyCurrency = {};

  this {
    _seed(initial);
  }

  static bool _typed(CustomFieldType type) => const {
    CustomFieldType.text,
    CustomFieldType.url,
    CustomFieldType.number,
    CustomFieldType.money,
  }.contains(type);

  void _seed(Map<String, Object?> initial) {
    for (final field in definitions) {
      final value = initial[field.key];
      if (value is Map<String, Object?>) {
        final code = value['currency'];
        if (code is String) _moneyCurrency[field.key] = code;
      }
      if (_typed(field.type)) {
        _texts[field.key] = TextEditingController(
          text: _initialText(field, value),
        );
      } else if (value != null) {
        _values[field.key] = value;
      }
    }
  }

  String _initialText(CustomFieldDefinition field, Object? value) =>
      switch ((field.type, value)) {
        (CustomFieldType.money, final Map<String, Object?> money) =>
          switch (money['amount']) {
            final int amount => NumberInput.minorToText(
              amount,
              decimals: Formatters.decimalsFor(currencyOf(field)),
            ),
            _ => '',
          },
        (CustomFieldType.number, final num number) => '$number'.replaceAll(
          '.',
          ',',
        ),
        (_, final String text) => text,
        _ => '',
      };

  String currencyOf(CustomFieldDefinition field) =>
      _moneyCurrency[field.key] ?? currency;

  TextEditingController textOf(String key) =>
      _texts.putIfAbsent(key, TextEditingController.new);

  Object? valueOf(String key) => _values[key];

  void set(String key, Object? value) {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
    notifyListeners();
  }

  void toggleOption(String key, String option) {
    final current = [...(_values[key] as List<Object?>? ?? const [])];
    current.contains(option) ? current.remove(option) : current.add(option);
    set(key, current.isEmpty ? null : current);
  }

  Map<String, Object?> body() => {
    for (final field in definitions) field.key: _read(field).value,
  };

  Map<String, String> problems() => {
    for (final field in definitions) field.key: ?_problem(field),
  };

  String? _problem(CustomFieldDefinition field) {
    final read = _read(field);
    if (read.error != null) return read.error;
    return field.isRequired && read.value == null
        ? 'Ce champ est obligatoire.'
        : null;
  }

  ({Object? value, String? error}) _read(CustomFieldDefinition field) {
    final text = _texts[field.key]?.text.trim() ?? '';
    return switch (field.type) {
      CustomFieldType.text || CustomFieldType.url => (
        value: text.isEmpty ? null : text,
        error:
            field.type == CustomFieldType.url &&
                text.isNotEmpty &&
                !RegExp(r'^https?://\S+$').hasMatch(text)
            ? 'Adresse invalide : elle doit commencer par http:// ou https://.'
            : null,
      ),
      CustomFieldType.number => _number(text),
      CustomFieldType.money => _money(field, text),
      CustomFieldType.date ||
      CustomFieldType.select ||
      CustomFieldType.term => (value: _values[field.key], error: null),
      CustomFieldType.boolean => (
        value: _values[field.key] ?? false,
        error: null,
      ),
      CustomFieldType.multiselect => (value: _values[field.key], error: null),
    };
  }

  ({Object? value, String? error}) _number(String text) {
    if (text.isEmpty) return (value: null, error: null);
    final cleaned = text
        .replaceAll(RegExp(r'[\s\u00A0]'), '')
        .replaceAll(',', '.');
    final value = int.tryParse(cleaned) ?? double.tryParse(cleaned);
    return value == null || (value is double && !value.isFinite)
        ? (value: null, error: 'Saisissez un nombre.')
        : (value: value, error: null);
  }

  ({Object? value, String? error}) _money(
    CustomFieldDefinition field,
    String text,
  ) {
    if (text.isEmpty) return (value: null, error: null);
    final code = currencyOf(field);
    final amount = NumberInput.minor(
      text,
      decimals: Formatters.decimalsFor(code),
    );
    return amount == null
        ? (value: null, error: 'Montant invalide.')
        : (value: {'amount': amount, 'currency': code}, error: null);
  }

  @override
  void dispose() {
    for (final controller in _texts.values) {
      controller.dispose();
    }
    super.dispose();
  }
}

DateTime? dayOf(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
