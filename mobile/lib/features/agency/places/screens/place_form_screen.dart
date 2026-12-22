import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../properties/viewmodels/write_guard.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_extra_icons.dart';
import '../../units/widgets/ag_notice.dart';
import '../models/place_draft.dart';
import '../viewmodels/place_form_controller.dart';
import '../viewmodels/place_form_viewmodel.dart';
import '../widgets/place_conflict_banner.dart';
import '../widgets/place_fields_card.dart';
import '../widgets/place_form_parts.dart';

class const PlaceFormScreen({super.key, final String? defaultCountry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<PlaceFormViewModel>();
    final title = model.isEdition ? 'Emplacement' : 'Localisation';
    final data = model.state.dataOrNull;
    if (data != null) {
      return _FormBody(
        key: ValueKey(model.isEdition),
        data: data,
        title: title,
        defaultCountry: defaultCountry,
      );
    }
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

class const _FormBody({
  super.key,
  required final PlaceFormData data,
  required final String title,
  final String? defaultCountry,
}) extends StatefulWidget {
  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState() extends State<_FormBody> {
  late final PlaceFormController _controller = PlaceFormController(
    switch (widget.data.detail) {
      final detail? => PlaceDraft.fromDetail(detail),
      null => PlaceDraft(
        country: widget.defaultCountry ?? const PlaceDraft().country,
      ),
    },
  )..attach();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickOnMap() async {
    final picked = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlaceMap,
      arguments: PlaceAddressArgs(_controller.draft),
    );
    if (picked is PlaceDraft && mounted) {
      _controller.fill(picked, 'Adresse choisie sur la carte.');
    }
  }

  Future<void> _submit() async {
    _controller.markTried();
    final draft = _controller.draft;
    if (draft.problems.isNotEmpty) return;
    final model = context.read<PlaceFormViewModel>();
    final id = await model.submit(draft);
    if (id == null || !mounted) return;
    showAgNotice(
      context,
      model.isEdition ? 'Emplacement modifié' : 'Emplacement enregistré',
    );
    if (!model.isEdition) Navigator.of(context).pop(id);
  }

  Future<void> _archive(bool archive) async {
    final model = context.read<PlaceFormViewModel>();
    final detail = model.state.dataOrNull?.detail;
    if (detail == null) return;
    if (archive && detail.summary.activeUnitsCount > 0) {
      final count = detail.summary.activeUnitsCount;
      showAgNotice(
        context,
        'Archivez d’abord les $count ${count > 1 ? 'unités actives' : 'unité active'} de ce site',
        error: true,
      );
      return;
    }
    final confirmed = await showAgConfirm(
      context,
      title: archive ? 'Archiver l’emplacement ?' : 'Restaurer l’emplacement ?',
      message: archive
          ? '« ${detail.name} » n’apparaîtra plus dans les emplacements actifs.'
          : '« ${detail.name} » redeviendra un emplacement actif.',
      confirmLabel: archive ? 'Archiver' : 'Restaurer',
      destructive: archive,
    );
    if (!confirmed || !mounted) return;
    final outcome = await model.setArchived(archived: archive);
    if (!mounted) return;
    switch (outcome) {
      case WriteSaved():
        showAgNotice(
          context,
          archive ? 'Emplacement archivé' : 'Emplacement restauré',
        );
      case WriteRejected(:final message):
        showAgNotice(context, message, error: true);
      case WriteSkipped():
        break;
    }
  }

  Future<void> _reload() async {
    final model = context.read<PlaceFormViewModel>();
    await model.reloadAfterConflict();
    final detail = model.state.dataOrNull?.detail;
    if (detail != null && mounted) {
      _controller.apply(PlaceDraft.fromDetail(detail));
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PlaceFormViewModel>();
    final edition = model.isEdition;
    final detail = model.state.dataOrNull?.detail;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final missing = _controller.draft.missingCount;
        final banner = model.conflict
            ? null
            : model.error ??
                  model.errors.unclaimed(const {
                    'name',
                    'type',
                    'address.line1',
                    'address.line2',
                    'address.postal_code',
                    'address.city',
                    'address.country',
                  });
        return AgSubPage(
          title: widget.title,
          actions: [
            PlaceHeaderAction(
              label: edition ? 'Repositionner' : 'Piquer',
              icon: AgIcons.compass,
              onPressed: _pickOnMap,
            ),
          ],
          dock: AgDock(
            children: [
              if (!edition && missing > 0)
                AgDockCount(
                  value: '$missing',
                  caption: missing > 1 ? 'champs requis' : 'champ requis',
                ),
              AgDockButton(
                label: edition
                    ? 'Enregistrer les modifications'
                    : 'Sauvegarder',
                icon: AgIcons.save,
                busy: model.busy,
                onPressed: _submit,
              ),
              if (edition && detail != null)
                AgDockSide(
                  label: detail.isArchived
                      ? 'Restaurer l’emplacement'
                      : 'Archiver l’emplacement',
                  icon: AgExtraIcons.archive,
                  danger: !detail.isArchived,
                  onPressed: () => _archive(!detail.isArchived),
                ),
            ],
          ),
          body: AgSubPage.list(
            withDock: true,
            top: 6,
            spacing: 8,
            children: [
              if (model.conflict)
                PlaceConflictBanner(
                  message: model.error ?? 'Cette fiche a changé entre-temps.',
                  onReload: _reload,
                ),
              if (banner != null)
                AgInfoBanner(
                  text: banner,
                  ink: AgColors.error,
                  background: AgColors.errorTint,
                  border: AgColors.error,
                ),
              if (!edition) PlaceQuickFill(controller: _controller),
              PlaceMapThumb(
                caption: edition
                    ? 'Repositionner sur la carte'
                    : 'Piquer sur la carte',
                semanticLabel: edition
                    ? 'Repositionner l’adresse sur la carte'
                    : 'Piquer l’adresse sur la carte',
                onTap: _pickOnMap,
              ),
              AgInfoBanner(
                text: edition
                    ? 'Modifiez l’adresse du site. Les unités rattachées gardent leur rattachement ; le nom, la rue, le code postal, la ville et le pays restent obligatoires.'
                    : 'Renseignez l’adresse du site. Le nom, la rue, le code postal, la ville et le pays sont obligatoires.',
              ),
              PlaceFieldsCard(controller: _controller, errors: model.errors),
            ],
          ),
        );
      },
    );
  }
}
