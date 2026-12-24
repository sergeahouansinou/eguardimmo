import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../shared/lookup_service.dart';
import '../../stock/widgets/stock_lookup_sheet.dart';
import '../../stock/widgets/stock_undo_note.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../models/drafts.dart';
import '../models/lot_args.dart';
import '../models/unit.dart';
import '../models/unit_characteristics.dart';
import '../models/unit_form_input.dart';
import '../viewmodels/unit_form_state.dart';
import '../viewmodels/unit_form_viewmodel.dart';
import '../widgets/lot_form_options.dart';
import '../widgets/lot_form_parts.dart';
import '../widgets/lot_icons.dart';
import '../widgets/lot_unit_form_fields.dart';

class const UnitFormScreen({super.key, required final UnitFormArgs args})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnitFormViewModel>();
    final title = viewModel.isEdition ? 'Modifier l’unité' : 'Nouvelle unité';
    final data = viewModel.state.dataOrNull;
    if (data != null) {
      return _UnitFormBody(
        key: ValueKey(data.detail?.summary.lockVersion),
        data: data,
        args: args,
        title: title,
      );
    }
    return AgSubPage(
      title: title,
      body: switch (viewModel.state) {
        Failed(:final message) => StateMessage(
          message: message,
          actionLabel: 'Réessayer',
          onAction: viewModel.load,
        ),
        _ => const Skeleton(kind: SkeletonKind.detail),
      },
    );
  }
}

class const _UnitFormBody({
  super.key,
  required final UnitFormData data,
  required final UnitFormArgs args,
  required final String title,
}) extends StatefulWidget {
  @override
  State<_UnitFormBody> createState() => _UnitFormBodyState();
}

class _UnitFormBodyState() extends State<_UnitFormBody> {
  static const _detailCount = 6;

  late final UnitFormState _form = UnitFormState(
    widget.data,
    propertyId: widget.args.propertyId,
    propertyName: widget.args.propertyName,
    parentUnitId: widget.args.parentUnitId,
    parentLabel: widget.args.parentLabel,
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    _form.markTried();
    if (_form.input.problems().any ||
        _form.typeId == null ||
        _form.effectivePropertyId == null) {
      return;
    }
    final saved = await context.read<UnitFormViewModel>().submit(_form.draft());
    if (saved == null || !mounted) return;
    showAgToast(
      context,
      _form.edition ? 'Unité modifiée avec succès' : 'Unité créée',
    );
    if (_form.series && !_form.edition) {
      _form.continueSeries(saved.summary.reference);
      return;
    }
    Navigator.of(context).pop(saved.id);
  }

  Future<void> _pickType() async {
    final types = widget.data.types;
    final picked = await showStockLookupSheet<String>(
      context,
      title: _form.edition ? 'Type de lot' : 'Type d’unité',
      searchHint: 'Rechercher un type',
      selected: _form.typeId,
      search: (query) async => [
        for (final type in types)
          if (type.label.toLowerCase().contains(query.trim().toLowerCase()))
            StockLookupOption(value: type.id, label: type.label),
      ],
    );
    if (picked?.value case final id?) _form.setType(id);
  }

  Future<void> _pickProperty() async {
    final model = context.read<UnitFormViewModel>();
    final lookup = context.read<LookupService>();
    final picked = await showStockLookupSheet<String>(
      context,
      title: 'Propriété',
      searchHint: 'Rechercher une propriété',
      selected: _form.propertyIdValue,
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
    if (picked?.value case final id?) _form.setProperty(id, picked!.label);
  }

  Future<void> _pickParent() async {
    final propertyId = _form.effectivePropertyId;
    if (propertyId == null) return;
    final model = context.read<UnitFormViewModel>();
    final lookup = context.read<LookupService>();
    final picked = await showStockLookupSheet<String>(
      context,
      title: 'Unité de rattachement',
      searchHint: 'Rechercher une unité',
      selected: _form.parentId,
      search: (query) async => [
        for (final unit in await lookup.units(
          model.organization,
          q: query,
          propertyId: propertyId,
          rootOnly: true,
        ))
          if (unit.id != _form.unit?.id)
            StockLookupOption(
              value: unit.id,
              label: unit.reference,
              sub: unit.typeLabel,
            ),
      ],
    );
    if (picked?.value case final id?) _form.setParent(id, picked!.label);
  }

  Future<void> _copyLast({required bool series}) async {
    final model = context.read<UnitFormViewModel>();
    UnitSummary? last;
    try {
      last = await model.lastUnit(propertyId: _form.propertyIdValue);
    } on ApiException catch (error) {
      if (mounted) showAgToast(context, ApiErrorText.of(error));
      return;
    }
    if (!mounted) return;
    if (last == null) {
      showAgToast(context, 'Aucune unité à copier.');
      return;
    }
    _form.copyFrom(last, asSeries: series);
  }

  void _manageImages() {
    final unit = _form.unit!;
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitImages,
      arguments: UnitImagesArgs(unit.id, reference: unit.reference),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<UnitFormViewModel>();
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) {
        final form = _form;
        final edition = form.edition;
        final input = form.input;
        final problems = form.tried
            ? input.problems()
            : const UnitFormProblems();
        final errors = model.errors;
        final sense = form.sense;
        final parentError = problems.parent ?? errors.of('parent_unit_id');
        final banner = model.conflict || model.houseRefused
            ? null
            : errors.unclaimed(const {
                    'property_id',
                    'parent_unit_id',
                    'unit_type_term_id',
                    UnitFormViewModel.referenceKey,
                    'floor',
                    'surface_hundredths',
                  }) ??
                  model.error;
        final missing = input.missing;
        return AgSubPage(
          title: widget.title,
          dock: AgDock(
            children: [
              if (!edition && missing > 0)
                AgDockCount(
                  value: '$missing',
                  caption: missing > 1 ? 'champs requis' : 'champ requis',
                ),
              AgDockButton(
                label: edition ? 'Sauvegarder' : 'Créer l’unité',
                icon: edition ? null : AgIcons.save,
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
              if (model.conflict) ...[
                AgInfoBanner(
                  text: model.error ?? 'Cette fiche a changé entre-temps.',
                  ink: AgColors.error,
                  background: AgColors.errorTint,
                  border: AgColors.error,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: model.reloadAfterConflict,
                    child: const Text('Recharger la fiche'),
                  ),
                ),
              ],
              if (banner != null)
                AgInfoBanner(
                  text: banner,
                  ink: AgColors.error,
                  background: AgColors.errorTint,
                  border: AgColors.error,
                ),
              if (!edition) ...[
                AgQuickActions(
                  actions: [
                    AgQuickAction(
                      label: 'Dernière unité',
                      icon: LotIcons.copy,
                      onPressed: () => _copyLast(series: false),
                    ),
                    AgQuickAction(
                      label: 'En série',
                      icon: LotIcons.series,
                      onPressed: () => _copyLast(series: true),
                    ),
                  ],
                ),
                if (form.note case final note?)
                  StockUndoNote(message: note, onUndo: form.undo),
                const LotFormTitle('Propriété'),
                AgFormGroup(
                  children: [
                    AgFieldBlock(
                      label: 'Propriété',
                      required: true,
                      error: problems.property ?? errors.of('property_id'),
                      child: AgSelectValue(
                        text: form.propertyNameValue ?? 'Choisir la propriété',
                        placeholder: form.propertyNameValue == null,
                        onTap: _pickProperty,
                      ),
                    ),
                    AgFieldBlock(
                      label: 'Type d’unité',
                      required: true,
                      error: errors.of('unit_type_term_id'),
                      child: AgSelectValue(
                        text: form.typeLabel ?? 'Choisir le type',
                        placeholder: form.typeLabel == null,
                        onTap: _pickType,
                      ),
                    ),
                  ],
                ),
              ],
              LotFormTitle(edition ? 'Informations' : 'Informations générales'),
              LotUnitFormInfo(
                form: form,
                model: model,
                problems: problems,
                onPickType: _pickType,
              ),
              if (edition && form.annex)
                LotParentBlock(
                  label: form.parentLabelValue,
                  error: parentError,
                  onTap: _pickParent,
                ),
              if (edition)
                LotPhotosCard(
                  unit: form.unit!,
                  organization: model.organization,
                  onManage: _manageImages,
                ),
              if (!edition && form.more && sense == UnitSense.residential) ...[
                const LotFormTitle('Composition'),
                LotCompositionFields(
                  counts: form.counts,
                  error:
                      problems.composition ??
                      errors.of('characteristics.rooms'),
                  onChanged: form.touch,
                ),
              ],
              if (edition)
                LotEditCharacteristics(form: form)
              else ...[
                const LotFormTitle('Options'),
                AgFormGroup(
                  children: [
                    for (final flag in LotFlags.of(sense))
                      LotOptionRow(
                        label: flag.label,
                        icon: flag.icon,
                        glyph: flag.glyph,
                        value: form.flags[flag.key] ?? false,
                        onChanged: (value) => form.setFlag(flag.key, value),
                      ),
                    LotOptionRow(
                      label: 'Annexe d’une autre unité',
                      icon: LotIcons.annex,
                      value: form.annex,
                      onChanged: form.setAnnex,
                    ),
                  ],
                ),
                if (form.annex)
                  LotParentBlock(
                    label: form.parentLabelValue,
                    error: parentError,
                    note: form.propertyIdValue == null
                        ? 'Choisissez d’abord la propriété.'
                        : null,
                    onTap: form.propertyIdValue == null ? null : _pickParent,
                  ),
                if (!form.more)
                  AgDisclosureLink(
                    label:
                        'Ajouter des détails · $_detailCount champs facultatifs',
                    onPressed: form.showMore,
                  ),
              ],
              if (model.houseRefused)
                const LotNote(
                  'Une maison ne compte qu’un seul lot principal actif. Créez cette unité comme annexe.',
                  error: true,
                ),
            ],
          ),
        );
      },
    );
  }
}
