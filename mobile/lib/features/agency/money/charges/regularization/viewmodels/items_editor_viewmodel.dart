import 'dart:convert';

import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../common/models/charges_choices.dart';
import '../models/exercise.dart';
import '../models/exercise_input.dart';
import '../models/items_editor_data.dart';
import '../services/exercises_service.dart';
import '../services/keys_service.dart';
import 'guarded_writes.dart';

class ItemsEditorViewModel(
  final ExercisesService _service,
  final KeysService _keys,
  final Future<List<UnitChoice>> Function(String propertyId) _unitsOf,
  final String organization,
  final String currency,
  final ExerciseDetail exercise, {
  super.logger,
}) extends AsyncViewModel<ItemsEditorData>
    with IdempotentWrites<ItemsEditorData>, GuardedWrites<ItemsEditorData> {
  static const unreadable =
      'Un montant ou une quantité saisis est illisible : corrigez le poste concerné.';

  late List<ItemDraft> _drafts = [
    for (final item in exercise.items) ItemDraft.fromItem(item, currency),
  ];
  bool _dirty = false;

  List<ItemDraft> get drafts => List.unmodifiable(_drafts);
  bool get dirty => _dirty;

  @override
  Future<ItemsEditorData> fetch() async {
    final propertyId = exercise.exercise.propertyId;
    final expenses = _service.sourceExpenses(organization, propertyId);
    final keys = _keys.list(organization, propertyId);
    final units = _unitsOf(propertyId);
    await Future.wait<Object?>([expenses, keys, units]);
    return ItemsEditorData(
      expenses: [
        for (final expense in await expenses)
          if (expense.recoverableAmount.minor > 0) expense,
      ],
      keys: await keys,
      units: await units,
    );
  }

  void put(ItemDraft draft, {int? index}) {
    _drafts = [..._drafts];
    if (index == null) {
      _drafts.add(draft);
    } else {
      _drafts[index] = draft;
    }
    _dirty = true;
    notifySafely();
  }

  void remove(int index) {
    _drafts = [..._drafts]..removeAt(index);
    _dirty = true;
    notifySafely();
  }

  Future<WriteResult> save() async {
    final data = state.dataOrNull;
    if (data == null) return const WriteIgnored();
    final items = <Map<String, Object?>>[];
    for (final draft in _drafts) {
      final json = draft.toJson(
        currency,
        consumption: data.isConsumption(draft.keyId),
      );
      if (json == null) return const WriteRefused(unreadable);
      items.add(json);
    }
    final result = await guardedWrite(
      'items|${exercise.exercise.id}|${jsonEncode(items)}',
      (key) => _service.update(
        organization,
        exercise.exercise.id,
        lockVersion: exercise.exercise.lockVersion,
        items: items,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone) _dirty = false;
    return result;
  }
}
