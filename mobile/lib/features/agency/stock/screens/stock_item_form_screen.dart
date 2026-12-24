import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/utils/amount_input.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../shared/lookup_service.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../models/item_form_rules.dart';
import '../models/stock_category.dart';
import '../models/stock_item.dart';
import '../services/stock_service.dart';
import '../viewmodels/stock_item_form_viewmodel.dart';
import '../widgets/stock_icons.dart';
import '../widgets/stock_lookup_sheet.dart';
import '../widgets/stock_pick_sheet.dart';
import '../widgets/stock_section_title.dart';
import '../widgets/stock_select_row.dart';
import '../widgets/stock_undo_note.dart';

class const StockItemFormScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<StockItemFormViewModel>();
    final title = model.isEdition ? 'Modifier l’article' : 'Nouvel article';
    final data = model.state.dataOrNull;
    if (data != null) return _FormBody(data: data, title: title);
    return AgSubPage(
      title: title,
      body: switch (model.state) {
        Failed(:final message) => StateMessage(
          message: message,
          actionLabel: 'Réessayer',
          onAction: model.load,
        ),
        _ => const Skeleton(kind: SkeletonKind.detail),
      },
    );
  }
}

class _Snapshot({
  required final String name,
  required final StockCategory category,
  required final String unit,
  required final StockRef? property,
  required final StockRef? supplier,
  required final String minimum,
  required final String maximum,
  required final String cost,
  required final String location,
  required final String notes,
  required final bool more,
}) {}

class const _FormBody({
  required final ItemFormData data,
  required final String title,
}) extends StatefulWidget {
  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState() extends State<_FormBody> {
  static const _units = [
    'pièce',
    'litre',
    'kg',
    'rouleau',
    'carton',
    'boîte',
    'pack',
    'bidon',
    'kit',
    'paire',
  ];
  static const _detailCount = 6;

  late final StockItem? _item = widget.data.item;
  late final String _currency = widget.data.currency;
  late final _name = TextEditingController(text: _item?.name);
  late final _minimum = TextEditingController(
    text: _item == null ? '' : '${_item.minQuantity}',
  );
  late final _maximum = TextEditingController(
    text: '${_item?.maxQuantity ?? ''}',
  );
  late final _cost = TextEditingController(
    text: _item == null
        ? ''
        : AmountInput.editable(_item.unitCostMinor, _currency),
  );
  late final _location = TextEditingController(text: _item?.location);
  late final _notes = TextEditingController(text: _item?.notes);
  late StockCategory _category = _item?.category ?? StockCategory.values.first;
  late String _unit = _item?.unit ?? _units.first;
  late StockRef? _property = _item?.property;
  late StockRef? _supplier = _item?.supplier;
  late bool _more = _item != null;
  bool _tried = false;
  String? _copyMessage;
  _Snapshot? _before;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _minimum,
      _maximum,
      _cost,
      _location,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  ItemFormInput get _input => ItemFormInput(
    name: _name.text,
    minimum: _minimum.text,
    maximum: _maximum.text,
    cost: _cost.text,
    location: _location.text,
    notes: _notes.text,
    currency: _currency,
  );

  Future<void> _submit() async {
    setState(() => _tried = true);
    final input = _input;
    if (input.problems().any) return;
    final model = context.read<StockItemFormViewModel>();
    final id = await model.submit(
      input.draft(
        category: _category,
        unit: _unit,
        supplierId: _supplier?.id,
        propertyId: _property?.id,
      ),
    );
    if (id == null || !mounted) return;
    showAgToast(
      context,
      model.isEdition ? 'Article enregistré' : 'Article créé avec succès',
    );
    Navigator.of(context).pop(id);
  }

  Future<void> _pickCategory() async {
    final picked = await showStockPickSheet<StockCategory>(
      context,
      title: 'Catégorie',
      selected: _category,
      options: [
        for (final category in StockCategory.values)
          StockPick(
            value: category,
            label: category.label,
            leading: StockCategoryIcon(category, color: AgColors.accent),
          ),
      ],
    );
    if (picked != null) setState(() => _category = picked);
  }

  Future<void> _pickUnit() async {
    final picked = await showStockPickSheet<String>(
      context,
      title: 'Unité',
      selected: _unit,
      options: [
        for (final unit in {..._units, _unit})
          StockPick(value: unit, label: unit),
      ],
    );
    if (picked != null) setState(() => _unit = picked);
  }

  Future<void> _pickProperty() async {
    final model = context.read<StockItemFormViewModel>();
    final lookup = context.read<LookupService>();
    final picked = await showStockLookupSheet<String>(
      context,
      title: 'Propriété concernée',
      searchHint: 'Rechercher une propriété',
      noneLabel: 'Aucune (stock général)',
      selected: _property?.id,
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
    setState(
      () => _property = picked.value == null
          ? null
          : StockRef(id: picked.value!, name: picked.label),
    );
  }

  Future<void> _pickSupplier() async {
    final model = context.read<StockItemFormViewModel>();
    final lookup = context.read<LookupService>();
    final picked = await showStockLookupSheet<String>(
      context,
      title: 'Fournisseur',
      searchHint: 'Rechercher un fournisseur',
      noneLabel: 'Aucun fournisseur',
      selected: _supplier?.id,
      search: (query) async => [
        for (final party in await lookup.parties(model.organization, q: query))
          StockLookupOption(
            value: party.id,
            label: party.name,
            sub: party.contact,
          ),
      ],
    );
    if (picked == null) return;
    setState(
      () => _supplier = picked.value == null
          ? null
          : StockRef(id: picked.value!, name: picked.label),
    );
  }

  Future<void> _duplicate() async {
    final model = context.read<StockItemFormViewModel>();
    final service = context.read<StockService>();
    final picked = await showStockLookupSheet<StockItem>(
      context,
      title: 'Dupliquer un article',
      searchHint: 'Rechercher un article',
      search: (query) async => [
        for (final item in (await service.items(
          model.organization,
          search: query,
        )).items)
          StockLookupOption(
            value: item,
            label: item.name,
            sub: '${item.category.label} · ${item.unit}',
          ),
      ],
    );
    final source = picked?.value;
    if (source == null || !mounted) return;
    setState(() {
      _before ??= _Snapshot(
        name: _name.text,
        category: _category,
        unit: _unit,
        property: _property,
        supplier: _supplier,
        minimum: _minimum.text,
        maximum: _maximum.text,
        cost: _cost.text,
        location: _location.text,
        notes: _notes.text,
        more: _more,
      );
      _name.text = '${source.name} (copie)';
      _category = source.category;
      _unit = source.unit;
      _property = source.property;
      _supplier = source.supplier;
      _minimum.text = '${source.minQuantity}';
      _maximum.text = '${source.maxQuantity ?? ''}';
      _cost.text = AmountInput.editable(source.unitCostMinor, _currency);
      _location.text = source.location ?? '';
      _notes.text = source.notes ?? '';
      _more = true;
      _copyMessage = 'Copie de « ${source.name} ».';
    });
  }

  void _undoCopy() {
    final before = _before;
    if (before == null) return;
    setState(() {
      _name.text = before.name;
      _category = before.category;
      _unit = before.unit;
      _property = before.property;
      _supplier = before.supplier;
      _minimum.text = before.minimum;
      _maximum.text = before.maximum;
      _cost.text = before.cost;
      _location.text = before.location;
      _notes.text = before.notes;
      _more = before.more;
      _copyMessage = null;
      _before = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<StockItemFormViewModel>();
    final input = _input;
    final problems = _tried ? input.problems() : const ItemFormProblems();
    final errors = model.errors;
    final missing = input.missing;
    final symbol = NumberFormat.simpleCurrency(
      locale: Formatters.locale,
      name: _currency,
    ).currencySymbol;
    final splitHeight = MediaQuery.textScalerOf(context).scale(26);
    final rangeError =
        problems.range ??
        errors.of(StockItemFormViewModel.rangeKey) ??
        errors.of('max_quantity');
    final banner =
        model.error ??
        errors.unclaimed(const {
          'name',
          'category',
          'unit',
          'min_quantity',
          'max_quantity',
          'unit_cost_minor',
          'supplier_id',
          'property_id',
          'location',
          'notes',
        });
    return AgSubPage(
      title: widget.title,
      dock: AgDock(
        children: [
          if (missing > 0)
            AgDockCount(
              value: '$missing',
              caption: missing > 1 ? 'champs requis' : 'champ requis',
            ),
          AgDockButton(
            label: model.isEdition ? 'Enregistrer' : 'Créer l’article',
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
          if (!model.isEdition) ...[
            AgQuickActions(
              actions: [
                AgQuickAction(
                  label: 'Dupliquer',
                  icon: StockIcons.copy,
                  onPressed: _duplicate,
                ),
              ],
            ),
            if (_copyMessage case final message?)
              StockUndoNote(message: message, onUndo: _undoCopy),
          ],
          const StockSectionTitle(title: 'Article', rule: false),
          AgFormGroup(
            children: [
              AgFieldRow(
                label: 'Nom',
                required: true,
                error: problems.name ?? errors.of('name'),
                child: AgInlineInput(
                  controller: _name,
                  hint: 'Nom de l’article…',
                  semanticLabel: 'Nom',
                  invalid: problems.name != null || errors.of('name') != null,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      ItemFormInput.nameLimit + 1,
                    ),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const StockSectionTitle(title: 'Classification', rule: false),
          AgFormGroup(
            children: [
              AgFieldBlock(
                label: 'Catégorie',
                error: errors.of('category'),
                child: StockSelectRow(
                  text: _category.label,
                  leading: StockCategoryIcon(
                    _category,
                    size: 18,
                    color: AgColors.accent,
                  ),
                  onTap: _pickCategory,
                ),
              ),
              AgFieldBlock(
                label: 'Unité',
                error: errors.of('unit'),
                child: StockSelectRow(text: _unit, onTap: _pickUnit),
              ),
              AgFieldBlock(
                label: 'Propriété (optionnel)',
                error: errors.of('property_id'),
                child: StockSelectRow(
                  text: _property?.name ?? 'Aucune (stock général)',
                  leading: const Icon(
                    StockIcons.building,
                    size: 18,
                    color: AgColors.accent,
                  ),
                  onTap: _pickProperty,
                ),
              ),
            ],
          ),
          if (_more) ...[
            const StockSectionTitle(title: 'Stock', rule: false),
            AgFormGroup(
              children: [
                AgSplitFields(
                  left: AgSplitField(
                    label: 'Seuil minimum',
                    child: AgInlineInput(
                      controller: _minimum,
                      hint: '0',
                      semanticLabel: 'Seuil minimum',
                      height: splitHeight,
                      invalid: rangeError != null,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  right: AgSplitField(
                    label: 'Stock maximum',
                    child: AgInlineInput(
                      controller: _maximum,
                      hint: '0',
                      semanticLabel: 'Stock maximum',
                      height: splitHeight,
                      invalid: rangeError != null,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
                if (rangeError != null) AgFieldError(message: rangeError),
                AgFieldRow(
                  label: 'Coût unitaire ($symbol)',
                  error: problems.cost ?? errors.of('unit_cost_minor'),
                  child: AgInlineInput(
                    controller: _cost,
                    hint: Formatters.decimalsFor(_currency) == 0 ? '0' : '0,00',
                    semanticLabel: 'Coût unitaire',
                    invalid:
                        problems.cost != null ||
                        errors.of('unit_cost_minor') != null,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const StockSectionTitle(title: 'Logistique', rule: false),
            AgFormGroup(
              children: [
                AgFieldRow(
                  label: 'Fournisseur',
                  error: errors.of('supplier_id'),
                  child: StockSelectRow(
                    text: _supplier?.name ?? 'Choisir un fournisseur',
                    placeholder: _supplier == null,
                    onTap: _pickSupplier,
                  ),
                ),
                AgFieldRow(
                  label: 'Emplacement de stockage',
                  error: problems.location ?? errors.of('location'),
                  child: AgInlineInput(
                    controller: _location,
                    hint: 'Ex : Entrepôt A, étagère 3…',
                    semanticLabel: 'Emplacement de stockage',
                    invalid:
                        problems.location != null ||
                        errors.of('location') != null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                AgFieldBlock(
                  label: 'Notes',
                  error: problems.notes ?? errors.of('notes'),
                  child: AgInlineInput(
                    controller: _notes,
                    hint: 'Notes internes (optionnel)…',
                    semanticLabel: 'Notes',
                    height: 64,
                    maxLines: 3,
                    invalid:
                        problems.notes != null || errors.of('notes') != null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ] else
            AgDisclosureLink(
              label: 'Ajouter des détails · $_detailCount champs facultatifs',
              onPressed: () => setState(() => _more = true),
            ),
        ],
      ),
    );
  }
}
