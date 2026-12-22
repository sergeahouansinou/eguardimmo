import 'package:flutter/widgets.dart';

import '../../forms/number_input.dart';
import '../models/catalog_tag.dart';
import '../models/drafts.dart';
import '../models/unit.dart';
import '../models/unit_characteristics.dart';
import '../models/unit_form_input.dart';
import 'unit_form_viewmodel.dart';

class _Snapshot({
  required final String? propertyId,
  required final String? propertyName,
  required final String? typeId,
  required final String reference,
  required final String floor,
  required final String surface,
  required final List<String> counts,
  required final bool more,
  required final bool series,
}) {}

/// Saisie en cours du formulaire d'un lot (création ou modification) : champs,
/// choix, remplissage rapide avec retour arrière.
class UnitFormState(
  final UnitFormData data, {
  final String? propertyId,
  final String? propertyName,
  final String? parentUnitId,
  final String? parentLabel,
}) extends ChangeNotifier {
  static const countKeys = [
    'rooms',
    'bedrooms',
    'bathrooms',
    'construction_year',
  ];
  static const countLabels = {
    'rooms': 'Pièces',
    'bedrooms': 'Chambres',
    'bathrooms': 'Salles de bain',
  };
  static const _countMax = {'rooms': 100, 'bedrooms': 100, 'bathrooms': 50};

  late final UnitSummary? unit = data.detail?.summary;
  bool get edition => unit != null;
  late final Map<String, Object?> _initial = unit?.characteristics ?? const {};

  late final reference = TextEditingController(text: unit?.reference);
  late final floor = TextEditingController(text: '${unit?.floor ?? ''}');
  late final surface = TextEditingController(text: _surfaceText(unit));
  late final spot = TextEditingController(text: _initialText('spot_number'));
  late final Map<String, TextEditingController> counts = {
    for (final key in countKeys)
      key: TextEditingController(text: _initialText(key)),
  };
  final Map<String, bool> flags = {};

  late String? typeId = unit?.type.id ?? _defaultType;
  late String? propertyIdValue = propertyId;
  late String? propertyNameValue = propertyName;
  late bool annex = unit?.parentUnitId != null || parentUnitId != null;
  late String? parentId = unit?.parentUnitId ?? parentUnitId;
  late String? parentLabelValue = data.parent?.reference ?? parentLabel;
  late bool more = edition;
  bool tried = false;
  bool series = false;
  String? note;
  String? overflow;
  _Snapshot? _before;

  this {
    for (final entry in _initial.entries) {
      if (entry.value case final bool value) flags[entry.key] = value;
    }
  }

  static String _surfaceText(UnitSummary? unit) =>
      switch (unit?.surfaceHundredths) {
        final hundredths? => NumberInput.minorToText(hundredths, decimals: 2),
        null => '',
      };

  String _initialText(String key) => switch (_initial[key]) {
    final int value => '$value',
    final String value => value,
    _ => '',
  };

  String? get _defaultType {
    for (final type in data.types) {
      if (type.key == 'apartment') return type.id;
    }
    return data.types.isEmpty ? null : data.types.first.id;
  }

  UnitSense? get sense {
    for (final type in data.types) {
      if (type.id == typeId) return UnitSense.of(type.semanticKey);
    }
    return unit?.type.sense;
  }

  String? get typeLabel {
    for (final type in data.types) {
      if (type.id == typeId) return type.label;
    }
    return null;
  }

  String? get effectivePropertyId =>
      edition ? unit!.propertyId : propertyIdValue;

  UnitFormInput get input => UnitFormInput(
    edition: edition,
    reference: reference.text,
    floor: floor.text,
    surface: surface.text,
    hasProperty: edition || propertyIdValue != null,
    annex: annex,
    hasParent: parentId != null,
    rooms: counts['rooms']!.text,
    bedrooms: counts['bedrooms']!.text,
    bathrooms: counts['bathrooms']!.text,
    year: counts['construction_year']!.text,
    residential: !edition && sense == UnitSense.residential,
  );

  void touch() => notifyListeners();

  void markTried() {
    tried = true;
    notifyListeners();
  }

  void showMore() {
    more = true;
    notifyListeners();
  }

  void setType(String id) {
    typeId = id;
    flags.clear();
    overflow = null;
    notifyListeners();
  }

  void setProperty(String id, String name) {
    propertyIdValue = id;
    propertyNameValue = name;
    parentId = null;
    parentLabelValue = null;
    notifyListeners();
  }

  void setParent(String id, String label) {
    parentId = id;
    parentLabelValue = label;
    notifyListeners();
  }

  void setAnnex(bool value) {
    annex = value;
    if (!value) {
      parentId = null;
      parentLabelValue = null;
    }
    notifyListeners();
  }

  void setFlag(String key, bool value) {
    flags[key] = value;
    notifyListeners();
  }

  void step(String key, int delta) {
    final controller = counts[key]!;
    final value = (UnitFormInput.integer(controller.text) ?? 0) + delta;
    if (value < 0) return;
    if (value > _countMax[key]!) {
      overflow =
          '${countLabels[key]} : ${_countMax[key]} au maximum par unité.';
    } else {
      overflow = null;
      controller.text = value == 0 ? '' : '$value';
    }
    notifyListeners();
  }

  UnitDraft draft() => UnitDraft(
    propertyId: effectivePropertyId!,
    parentUnitId: annex ? parentId : null,
    unitTypeTermId: typeId!,
    reference: reference.text,
    floor: input.floorValue,
    surfaceHundredths: input.surfaceValue,
    characteristics: _characteristics(),
    customFields: unit?.customFields ?? const {},
    tagIds: [
      for (final tag in data.detail?.tags ?? const <CatalogTag>[]) tag.id,
    ],
  );

  Map<String, Object?> _characteristics() {
    final kind = sense;
    final body = <String, Object?>{
      for (final spec in UnitCharacteristics.of(kind))
        if (_initial[spec.key] != null) spec.key: _initial[spec.key],
    };
    void put(String key, Object? value) =>
        value == null ? body.remove(key) : body[key] = value;
    if (kind == UnitSense.residential) {
      for (final key in countKeys) {
        put(key, UnitFormInput.integer(counts[key]!.text));
      }
    }
    if (kind == UnitSense.parking) {
      final text = spot.text.trim();
      put('spot_number', text.isEmpty ? null : text);
    }
    for (final spec in UnitCharacteristics.of(kind)) {
      if (spec.kind == CharacteristicKind.boolean) {
        body[spec.key] = flags[spec.key] ?? false;
      }
    }
    return body;
  }

  void continueSeries(String createdReference) {
    tried = false;
    reference.text = UnitFormInput.successor(createdReference);
    note = null;
    _before = null;
    notifyListeners();
  }

  _Snapshot _snapshot() => _Snapshot(
    propertyId: propertyIdValue,
    propertyName: propertyNameValue,
    typeId: typeId,
    reference: reference.text,
    floor: floor.text,
    surface: surface.text,
    counts: [for (final key in countKeys) counts[key]!.text],
    more: more,
    series: series,
  );

  void copyFrom(UnitSummary last, {required bool asSeries}) {
    final next = UnitFormInput.successor(last.reference);
    _before ??= _snapshot();
    propertyIdValue = last.propertyId;
    propertyNameValue = last.propertyName;
    typeId = last.type.id;
    reference.text = next;
    floor.text = '${last.floor ?? ''}';
    flags
      ..clear()
      ..addAll({
        for (final entry in last.characteristics.entries)
          if (entry.value case final bool value) entry.key: value,
      });
    if (!asSeries) {
      surface.text = _surfaceText(last);
      for (final key in countKeys) {
        counts[key]!.text = switch (last.characteristics[key]) {
          final int value => '$value',
          _ => '',
        };
      }
      more = true;
    }
    series = asSeries;
    note = asSeries
        ? 'Première unité de la série : $next.'
        : 'Copie de ${last.reference}, référence suivante proposée.';
    notifyListeners();
  }

  void undo() {
    final before = _before;
    if (before == null) return;
    propertyIdValue = before.propertyId;
    propertyNameValue = before.propertyName;
    typeId = before.typeId;
    reference.text = before.reference;
    floor.text = before.floor;
    surface.text = before.surface;
    for (var i = 0; i < countKeys.length; i++) {
      counts[countKeys[i]]!.text = before.counts[i];
    }
    more = before.more;
    series = before.series;
    note = null;
    _before = null;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final controller in [
      reference,
      floor,
      surface,
      spot,
      ...counts.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }
}
