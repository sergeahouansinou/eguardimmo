import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/initials.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../../leads/models/agency_lead.dart';
import '../../models/agency_access.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/lease_access.dart';
import '../models/lease_create_form.dart';
import '../viewmodels/lease_create_viewmodel.dart';
import '../viewmodels/lease_form_viewmodel.dart';
import '../widgets/create/create_atoms.dart';
import '../widgets/create/create_selection_sheet.dart';
import '../widgets/create/create_step_summary.dart';
import '../widgets/create/create_step_tenant.dart';
import '../widgets/create/create_step_terms.dart';
import '../widgets/create/create_step_unit.dart';
import '../widgets/create/create_steps.dart';

/// Nouveau contrat (92) : quatre étapes, remplissage rapide, contrôles de
/// création avant l'envoi du brouillon.
class const LeaseCreateScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseCreateViewModel>();
    final AgencyAccess? access = context
        .watch<AgencyAccessViewModel>()
        .state
        .dataOrNull;
    final readOnly = access != null && !LeaseAccess.canWrite(access);
    final loaded = viewModel.state.dataOrNull != null;
    final step = viewModel.step;
    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.back();
      },
      child: KitScreen(
        title: 'Nouveau contrat',
        dock: loaded && !readOnly ? _dock(context, viewModel) : null,
        body: AsyncBody<LeaseFormContext>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, _) => readOnly
              ? const KitList(
                  children: [
                    KitEmpty(
                      title: 'Lecture seule',
                      message: 'Votre rôle ne permet pas de créer un contrat de bail.',
                      icon: KitIcons.person,
                    ),
                  ],
                )
              : _Body(viewModel: viewModel),
        ),
      ),
    );
  }

  Widget _dock(BuildContext context, LeaseCreateViewModel viewModel) {
    final last = viewModel.isLast;
    final label = last ? 'Créer le contrat' : 'Continuer';
    final action = last ? () => _submit(context, viewModel) : viewModel.next;
    if (viewModel.step == 0) {
      return KitDock(primaryLabel: label, onPrimary: action);
    }
    return CreateDock(
      primaryLabel: label,
      onPrimary: action,
      onBack: viewModel.back,
      busy: viewModel.busy,
    );
  }

  Future<void> _submit(
    BuildContext context,
    LeaseCreateViewModel viewModel,
  ) async {
    final navigator = Navigator.of(context);
    final result = await viewModel.submit();
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        final created = viewModel.created;
        if (created == null) return;
        showKitToast(context, 'Contrat ${created.reference} créé en brouillon');
        await navigator.pushReplacementNamed<Object?, Object?>(
          RouteName.agencyLease,
          arguments: ResourceArgs(created.id),
        );
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }
}

class const _Body({required final LeaseCreateViewModel viewModel})
    extends StatelessWidget {
  Future<void> _pickUnit(BuildContext context) async {
    final lookup = context.read<LookupService>();
    final organization = viewModel.organization;
    final picked = await showCreateSelection<UnitOption>(
      context,
      title: 'Logement',
      searchHint: 'Rechercher un logement',
      selectedId: viewModel.form.unit?.id,
      load: (query) async => [
        for (final unit in await lookup.units(organization, q: query))
          SheetChoice(
            value: unit,
            id: unit.id,
            title: unit.name,
            subtitle: unit.propertyName,
          ),
      ],
    );
    if (picked != null) await viewModel.chooseUnit(picked);
  }

  Future<void> _allUnits(BuildContext context) async {
    final picked = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyLeaseUnitChoice,
    );
    if (picked is UnitOption) await viewModel.chooseUnit(picked);
  }

  Future<PartyOption?> _party(
    BuildContext context, {
    required String title,
    required String hint,
    String? selectedId,
    Set<String> excluded = const {},
  }) {
    final lookup = context.read<LookupService>();
    final organization = viewModel.organization;
    return showCreateSelection<PartyOption>(
      context,
      title: title,
      searchHint: hint,
      selectedId: selectedId,
      excluded: excluded,
      load: (query) async => [
        for (final party in await lookup.parties(organization, q: query))
          SheetChoice(
            value: party,
            id: party.id,
            title: party.name,
            subtitle: party.email ?? party.phone,
            initials: initialsOf(party.name),
          ),
      ],
    );
  }

  Future<void> _pickTenant(BuildContext context) async {
    final form = viewModel.form;
    final picked = await _party(
      context,
      title: 'Locataire principal',
      hint: 'Rechercher un locataire',
      selectedId: form.tenant?.id,
    );
    if (picked == null) return;
    viewModel.edit(
      (f) => f
        ..tenant = picked
        ..coTenants = [
          for (final other in f.coTenants)
            if (other.id != picked.id) other,
        ],
    );
  }

  Future<void> _addCoTenant(BuildContext context) async {
    final form = viewModel.form;
    final picked = await _party(
      context,
      title: 'Ajouter un co-titulaire',
      hint: 'Rechercher par nom…',
      excluded: {?form.tenant?.id, for (final p in form.coTenants) p.id},
    );
    if (picked != null) {
      viewModel.edit((f) => f.coTenants = [...f.coTenants, picked]);
    }
  }

  Future<void> _pickGuarantor(BuildContext context) async {
    final form = viewModel.form;
    final picked = await _party(
      context,
      title: 'Garant',
      hint: 'Rechercher par nom…',
      selectedId: form.guarantor?.id,
      excluded: {?form.tenant?.id, for (final p in form.coTenants) p.id},
    );
    if (picked != null) viewModel.edit((f) => f.guarantor = picked);
  }

  Future<void> _pickDate(BuildContext context) async {
    final current = viewModel.form.startsOn ?? DateTime.now();
    final picked = await showWheelDate(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Prise d’effet',
    );
    if (picked != null) {
      viewModel.edit(
        (f) => f.startsOn = DateTime(picked.year, picked.month, picked.day),
      );
    }
  }

  Future<void> _fromLead(BuildContext context) async {
    final leads = await _loadLeads(context);
    if (leads == null || !context.mounted) return;
    final picked = await showCreateSelection<AgencyLead>(
      context,
      title: 'Depuis un lead',
      searchHint: 'Rechercher un lead',
      load: (query) async {
        final needle = query.toLowerCase();
        return [
          for (final lead in leads)
            if (needle.isEmpty ||
                lead.requesterName.toLowerCase().contains(needle) ||
                lead.listing.name.toLowerCase().contains(needle))
              SheetChoice(
                value: lead,
                id: lead.id,
                title: lead.requesterName,
                subtitle: lead.listing.nameAndCity,
                initials: lead.initials,
              ),
        ];
      },
    );
    if (picked != null) await viewModel.applyLead(picked);
  }

  Future<List<AgencyLead>?> _loadLeads(BuildContext context) async {
    try {
      return await viewModel.loadLeads();
    } on Exception {
      if (context.mounted) {
        showKitToast(
          context,
          'Impossible de charger les leads. Réessayez dans un instant.',
          warning: true,
        );
      }
      return null;
    }
  }

  Widget _stepBody(BuildContext context, bool failed) {
    final form = viewModel.form;
    return switch (viewModel.step) {
      0 => CreateStepUnit(
        viewModel: viewModel,
        invalidUnit: failed,
        onPickUnit: () => _pickUnit(context),
        onAllUnits: () => _allUnits(context),
      ),
      1 => CreateStepTenant(
        viewModel: viewModel,
        invalidTenant: failed,
        onPickTenant: () => _pickTenant(context),
        onNewTenant: () =>
            Navigator.pushNamed<Object?>(context, RouteName.agencyTenantNew),
        onAddCoTenant: () => _addCoTenant(context),
        onPickGuarantor: () => _pickGuarantor(context),
      ),
      2 => CreateStepTerms(
        viewModel: viewModel,
        tried: failed,
        onPickDate: () => _pickDate(context),
      ),
      _ => CreateStepSummary(
        form: form,
        availability: viewModel.availability,
        onRecheck: viewModel.checkAvailability,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final form = viewModel.form;
    final step = viewModel.step;
    final failed = viewModel.error != null;
    final error = viewModel.error;
    return KitList(
      children: [
        CreateSteps(step: step, names: LeaseCreateViewModel.stepNames),
        if (step < 3)
          KitQuickFill(
            actions: [
              (
                CreateIcons.lastLease,
                'Dernier bail du lot',
                viewModel.applyLastLease,
              ),
              (CreateIcons.template, 'Bail vide type', viewModel.applyTemplate),
              (CreateIcons.lead, 'Depuis un lead', () => _fromLead(context)),
            ],
            message: viewModel.quickMessage,
            onUndo: viewModel.undoQuick,
          ),
        _stepBody(context, failed),
        if (!form.details && (step == 1 || step == 2))
          Align(
            alignment: Alignment.centerLeft,
            child: CreateLink(
              label: 'Ajouter des détails · 4 champs facultatifs',
              semanticLabel: 'Ajouter des détails',
              icon: KitIcons.plusCircle,
              onTap: () => viewModel.edit((f) => f.details = true),
            ),
          ),
        if (error != null)
          Semantics(liveRegion: true, child: Text(error, style: KitText.error)),
        if (step > 0) const SizedBox(height: 48),
      ],
    );
  }
}
