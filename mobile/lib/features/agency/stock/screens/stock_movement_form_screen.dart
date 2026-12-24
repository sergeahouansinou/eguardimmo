import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../shared/lookup_service.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../models/movement_form_rules.dart';
import '../models/movement_kind.dart';
import '../models/stock_item.dart';
import '../services/stock_service.dart';
import '../viewmodels/stock_movement_form_viewmodel.dart';
import '../widgets/stock_icons.dart';
import '../widgets/stock_kind_chips.dart';
import '../widgets/stock_level_summary.dart';
import '../widgets/stock_lookup_sheet.dart';
import '../widgets/stock_section_title.dart';
import '../widgets/stock_select_row.dart';
import '../widgets/stock_undo_note.dart';

class const StockMovementFormScreen({
  super.key,
  required final MovementKind kind,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<StockMovementFormViewModel>();
    const title = 'Nouveau mouvement';
    return switch (model.state) {
      Loaded(:final data) => _FormBody(item: data, kind: kind),
      Failed(:final message) => AgSubPage(
        title: title,
        body: StateMessage(
          message: message,
          actionLabel: 'Réessayer',
          onAction: model.load,
        ),
      ),
      _ => const AgSubPage(
        title: title,
        body: Skeleton(kind: SkeletonKind.detail),
      ),
    };
  }
}

class const _FormBody({
  required final StockItem? item,
  required final MovementKind kind,
}) extends StatefulWidget {
  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState() extends State<_FormBody> {
  static const _detailCount = 2;

  late MovementKind _kind = widget.kind;
  late StockItem? _item = widget.item;
  final _quantity = TextEditingController();
  final _reason = TextEditingController();
  final _notes = TextEditingController();
  String? _propertyId;
  String? _propertyName;
  bool _more = false;
  bool _tried = false;
  String? _fillMessage;
  ({MovementKind kind, String quantity})? _before;

  @override
  void dispose() {
    for (final controller in [_quantity, _reason, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  MovementFormInput get _input => MovementFormInput(
    kind: _kind,
    item: _item,
    quantity: _quantity.text,
    reason: _reason.text,
    notes: _notes.text,
  );

  Future<void> _submit() async {
    setState(() => _tried = true);
    final input = _input;
    final draft = input.draft(propertyId: _propertyId);
    if (input.problems().any || draft == null) return;
    final saved = await context.read<StockMovementFormViewModel>().submit(
      draft,
    );
    if (!saved || !mounted) return;
    showAgToast(
      context,
      _kind.isAbsolute
          ? 'Stock ajusté avec succès'
          : 'Mouvement enregistré avec succès',
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _pickItem() async {
    final model = context.read<StockMovementFormViewModel>();
    final service = context.read<StockService>();
    final picked = await showStockLookupSheet<StockItem>(
      context,
      title: 'Sélectionner un article',
      searchHint: 'Rechercher un article',
      selected: _item,
      search: (query) async => [
        for (final item in (await service.items(
          model.organization,
          search: query,
          active: true,
        )).items)
          StockLookupOption(
            value: item,
            label: '${item.name} (${item.quantity} ${item.unit})',
          ),
      ],
    );
    final item = picked?.value;
    if (item == null) return;
    setState(() {
      _item = item;
      _fillMessage = null;
      _before = null;
    });
  }

  Future<void> _pickProperty() async {
    final model = context.read<StockMovementFormViewModel>();
    final lookup = context.read<LookupService>();
    final picked = await showStockLookupSheet<String>(
      context,
      title: 'Propriété concernée',
      searchHint: 'Rechercher une propriété',
      noneLabel: 'Aucune',
      selected: _propertyId,
      search: (query) async => [
        for (final property in await lookup.properties(
          model.organization,
          q: query,
        ))
          StockLookupOption(
            value: property.id,
            label: property.name,
            sub: property.city,
          ),
      ],
    );
    if (picked == null) return;
    setState(() {
      _propertyId = picked.value;
      _propertyName = picked.value == null ? null : picked.label;
    });
  }

  void _fillToMaximum() {
    final item = _item;
    final max = item?.maxQuantity;
    if (item == null || max == null || max <= item.quantity) return;
    setState(() {
      _before ??= (kind: _kind, quantity: _quantity.text);
      _kind = MovementKind.entry;
      _quantity.text = '${max - item.quantity}';
      _fillMessage = 'Quantité pour revenir au maximum.';
    });
  }

  void _undoFill() {
    final before = _before;
    if (before == null) return;
    setState(() {
      _kind = before.kind;
      _quantity.text = before.quantity;
      _fillMessage = null;
      _before = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<StockMovementFormViewModel>();
    final input = _input;
    final problems = _tried ? input.problems() : const MovementFormProblems();
    final errors = model.errors;
    final item = _item;
    final missing = input.missing;
    final adjust = _kind.isAbsolute;
    final quantityError = problems.quantity ?? errors.of('quantity');
    final itemError = problems.item ?? errors.of('item_id');
    final max = item?.maxQuantity;
    final banner =
        model.error ??
        errors.unclaimed(const {
          'item_id',
          'kind',
          'quantity',
          'property_id',
          'reason',
          'notes',
        });
    return AgSubPage(
      title: 'Nouveau mouvement',
      dock: AgDock(
        children: [
          if (missing > 0)
            AgDockCount(
              value: '$missing',
              caption: missing > 1 ? 'champs requis' : 'champ requis',
            ),
          AgDockButton(
            label: adjust ? 'Ajuster le stock' : 'Enregistrer le mouvement',
            icon: AgIcons.save,
            busy: model.busy,
            onPressed: _submit,
          ),
        ],
      ),
      body: AgSubPage.list(
        withDock: true,
        top: 6,
        spacing: 8,
        children: [
          if (banner != null)
            AgInfoBanner(
              text: banner,
              ink: AgColors.error,
              background: AgColors.errorTint,
              border: AgColors.error,
            ),
          AgQuickActions(
            actions: [
              AgQuickAction(
                label: 'Jusqu’au maximum',
                icon: StockIcons.toMaximum,
                onPressed: item != null && max != null && max > item.quantity
                    ? _fillToMaximum
                    : null,
              ),
            ],
          ),
          if (_fillMessage case final message?)
            StockUndoNote(message: message, onUndo: _undoFill),
          const StockSectionTitle(title: 'Type de mouvement', rule: false),
          StockKindChips(
            selected: _kind,
            onSelected: (kind) => setState(() => _kind = kind),
          ),
          const StockSectionTitle(title: 'Article', rule: false),
          AgFormGroup(
            children: [
              AgFieldBlock(
                label: 'Article',
                required: true,
                error: itemError,
                child: StockSelectRow(
                  text: item == null
                      ? 'Sélectionner un article'
                      : '${item.name} (${item.quantity} ${item.unit})',
                  placeholder: item == null,
                  onTap: _pickItem,
                ),
              ),
            ],
          ),
          if (item != null) StockLevelSummary(item: item, next: input.next),
          AgFormGroup(
            children: [
              AgFieldRow(
                label: adjust ? 'Nouveau stock (quantité absolue)' : 'Quantité',
                required: true,
                error: quantityError,
                child: AgInlineInput(
                  controller: _quantity,
                  hint: adjust ? 'Nouveau stock…' : 'Quantité…',
                  semanticLabel: adjust
                      ? 'Nouveau stock (quantité absolue)'
                      : 'Quantité',
                  invalid: quantityError != null,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const StockSectionTitle(title: 'Détails', rule: false),
          AgFormGroup(
            children: [
              AgFieldBlock(
                label: 'Propriété concernée (optionnel)',
                error: errors.of('property_id'),
                child: StockSelectRow(
                  text: _propertyName ?? 'Aucune',
                  leading: const Icon(
                    StockIcons.building,
                    size: 18,
                    color: AgColors.accent,
                  ),
                  onTap: _pickProperty,
                ),
              ),
              if (_more) ...[
                AgFieldRow(
                  label: 'Raison',
                  error: problems.reason ?? errors.of('reason'),
                  child: AgInlineInput(
                    controller: _reason,
                    hint: 'Raison du mouvement…',
                    semanticLabel: 'Raison',
                    invalid:
                        problems.reason != null || errors.of('reason') != null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                AgFieldBlock(
                  label: 'Notes',
                  error: problems.notes ?? errors.of('notes'),
                  child: AgInlineInput(
                    controller: _notes,
                    hint: 'Notes (optionnel)…',
                    semanticLabel: 'Notes',
                    height: 64,
                    maxLines: 3,
                    invalid:
                        problems.notes != null || errors.of('notes') != null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ],
          ),
          if (!_more)
            AgDisclosureLink(
              label: 'Ajouter des détails · $_detailCount champs facultatifs',
              onPressed: () => setState(() => _more = true),
            ),
        ],
      ),
    );
  }
}
