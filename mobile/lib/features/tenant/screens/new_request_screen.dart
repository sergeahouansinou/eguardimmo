import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/services/photo_picker.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_dock.dart';
import '../../spaces/widgets/space_fields.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_sheet.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/report_option.dart';
import '../models/tenant_intervention.dart';
import '../viewmodels/new_request_viewmodel.dart';
import '../widgets/request_form_parts.dart';

/// Écran 195 : « Signaler un incident ».
class const NewRequestScreen({super.key}) extends StatefulWidget {
  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState() extends State<NewRequestScreen> {
  static const _common = 'common';

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _room = TextEditingController();
  final _availability = TextEditingController();
  bool _validated = false;
  bool _more = false;
  String? _fillMessage;
  ({String title, String room, Choice? nature})? _before;
  String? _photoError;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _description]) {
      c.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _description]) {
      c.removeListener(_refresh);
    }
    _title.dispose();
    _description.dispose();
    _room.dispose();
    _availability.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _titleBad => _title.text.trim().length < 3;
  bool get _descriptionBad => _description.text.trim().length < 3;

  int _missing(NewRequestViewModel viewModel) =>
      (viewModel.nature == null ? 1 : 0) +
      (_titleBad ? 1 : 0) +
      (_descriptionBad ? 1 : 0);

  Future<void> _submit(NewRequestViewModel viewModel) async {
    if (viewModel.submitting) return;
    if (_missing(viewModel) > 0) {
      setState(() => _validated = true);
      return;
    }
    final created = await viewModel.submit(
      title: _title.text,
      description: _description.text,
      room: _room.text,
      availability: _availability.text,
    );
    if (created == null || !mounted) return;
    final failed = viewModel.failedPhotos;
    showHomeToast(
      context,
      failed == 0
          ? 'Incident signalé : l’agence a été prévenue'
          : 'Incident signalé, mais $failed photo${failed > 1 ? 's n’ont' : ' n’a'} pas pu être envoyée${failed > 1 ? 's' : ''}.',
      warning: failed > 0,
    );
    unawaited(
      Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.tenantRequest,
        arguments: ResourceArgs(created.id),
      ),
    );
  }

  Future<void> _addPhoto(
    NewRequestViewModel viewModel,
    PhotoSource source,
  ) async {
    final picker = context.read<PhotoPicker>();
    setState(() => _photoError = null);
    final PickedPhoto? photo;
    try {
      photo = await picker.pick(source);
    } on PlatformException catch (failure) {
      if (!mounted) return;
      setState(
        () => _photoError = failure.code.contains('access_denied')
            ? 'L’accès aux photos est refusé. Autorisez-le dans les réglages du téléphone.'
            : source == PhotoSource.camera
            ? 'L’appareil photo n’est pas disponible.'
            : AsyncViewModel.genericFailure,
      );
      return;
    }
    if (photo == null || !mounted) return;
    setState(() => _photoError = viewModel.addPhoto(photo!));
  }

  void _pickSource(NewRequestViewModel viewModel) => showPhotoSourceSheet(
    context,
    onPick: (source) => _addPhoto(viewModel, source),
  );

  Future<void> _repeat(
    NewRequestViewModel viewModel,
    ReportOption option,
  ) async {
    final TenantIntervention? last;
    try {
      last = await viewModel.latestRequest();
    } on Exception {
      if (!mounted) return;
      showHomeToast(context, AsyncViewModel.genericFailure, warning: true);
      return;
    }
    if (!mounted) return;
    if (last == null) {
      showHomeToast(
        context,
        'Aucun signalement précédent à reprendre.',
        warning: true,
      );
      return;
    }
    _before = (title: _title.text, room: _room.text, nature: viewModel.nature);
    final nature = option.natures
        .where((n) => n.label == last!.natureLabel)
        .firstOrNull;
    if (nature != null) viewModel.selectNature(nature);
    setState(() {
      _title.text = '${last!.title} (suite)';
      _room.text = last.place;
      _more = true;
      _fillMessage = 'Repris de votre dernier signalement.';
    });
  }

  void _undoFill(NewRequestViewModel viewModel) {
    final before = _before;
    if (before == null) return;
    setState(() {
      _title.text = before.title;
      _room.text = before.room;
      _fillMessage = null;
      _before = null;
    });
    if (before.nature != null) viewModel.selectNature(before.nature!);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewRequestViewModel>();
    final option = viewModel.option;
    final missing = _missing(viewModel);
    return SpaceDetail(
      title: 'Signaler un incident',
      dock: option == null
          ? null
          : SpDock(
              hint: missing == 0
                  ? null
                  : '$missing champ${missing > 1 ? 's' : ''} à remplir',
              primary: DockAction(
                label: viewModel.submitting ? 'Envoi…' : 'Signaler l’incident',
                onPressed: viewModel.submitting
                    ? null
                    : () => _submit(viewModel),
              ),
            ),
      body: AsyncBody<List<ReportOption>>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (options) => options.isEmpty,
        emptyTitle: 'Signalement indisponible',
        emptyMessage: 'Aucun bail actif ne permet de signaler un problème depuis ce compte.',
        builder: (context, options) => SpScroll(
          top: 4,
          bottom: 110,
          gap: 12,
          children: [
            if (options.length > 1) ...[
              const SectionHead(title: 'Logement concerné'),
              SpFieldSet(
                children: [
                  SpField(
                    label: 'Logement',
                    child: SpSelectField(
                      value: (option ?? options.first).label,
                      icon: SpIcons.building,
                      semanticLabel: 'Logement concerné',
                      onTap: () => pickSpOption<ReportOption>(
                        context,
                        title: 'Logement concerné',
                        selected: option ?? options.first,
                        onSelected: viewModel.selectLease,
                        options: [for (final o in options) (o, o.label)],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (option != null) ..._form(viewModel, option),
            if (viewModel.error case final message?)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    color: HomeColors.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _form(NewRequestViewModel viewModel, ReportOption option) {
    final natures = option.natures;
    final natureIndex = natures.indexWhere((n) => n == viewModel.nature);
    final places = [
      for (final unit in option.units) (unit.id, unit.label),
      if (option.commonAreaAllowed) (_common, 'Parties communes'),
    ];
    final placeId = viewModel.commonArea ? _common : viewModel.unit?.id;
    final urgency = viewModel.urgency ?? Urgency.normal;
    final remote = viewModel.fieldError('nature_term_id');
    return [
      FastFill(
        onPhoto: () => _pickSource(viewModel),
        onRepeat: () => _repeat(viewModel, option),
        message: _fillMessage,
        onUndo: () => _undoFill(viewModel),
      ),
      const _Alert(),
      const SectionHead(title: 'Le problème'),
      SpFieldSet(
        children: [
          SpField(
            label: 'Type de problème',
            required: true,
            error: _validated && viewModel.nature == null
                ? 'Choisissez un type de problème.'
                : remote,
            child: SpSelectField(
              value: natureIndex < 0
                  ? 'Choisir un type'
                  : natures[natureIndex].label,
              semanticLabel: 'Type de problème',
              onTap: () => pickSpOption<int>(
                context,
                title: 'Type de problème',
                selected: natureIndex,
                onSelected: (i) => viewModel.selectNature(natures[i]),
                options: [for (final (i, n) in natures.indexed) (i, n.label)],
              ),
            ),
          ),
          if (places.length > 1)
            SpField(
              label: 'Lieu',
              required: true,
              child: SpSegments<String>(
                label: 'Lieu',
                selected: placeId ?? places.first.$1,
                onSelected: (id) => id == _common
                    ? viewModel.selectCommonArea()
                    : viewModel.selectUnit(
                        option.units.firstWhere((u) => u.id == id),
                      ),
                options: places,
              ),
            ),
          if (_more && !viewModel.commonArea)
            SpField(
              label: 'Pièce concernée',
              child: SpInput(
                controller: _room,
                hint: 'Ex. Cuisine',
                maxLength: 80,
                action: TextInputAction.next,
              ),
            ),
          SpField(
            label: 'Titre',
            required: true,
            error: _validated && _titleBad
                ? 'Le titre doit faire au moins 3 caractères.'
                : viewModel.fieldError('title'),
            child: SpInput(
              controller: _title,
              hint: 'Ex. Fuite sous l’évier',
              maxLength: 120,
              invalid: _validated && _titleBad,
              action: TextInputAction.next,
            ),
          ),
          SpField(
            label: 'Description de l’incident',
            required: true,
            error: _validated && _descriptionBad
                ? 'Décrivez le problème (3 caractères au moins).'
                : viewModel.fieldError('description'),
            trailing: Text(
              '${_description.text.length} / 1000',
              style: SpText.tiny,
            ),
            child: SpInput(
              controller: _description,
              hint: 'Décrivez le problème en détail…',
              maxLength: 1000,
              minLines: 3,
              maxLines: 6,
              invalid: _validated && _descriptionBad,
            ),
          ),
        ],
      ),
      if (_more) ...[
        const SectionHead(title: 'Urgence'),
        SpFieldSet(
          children: [
            SpField(
              label: 'Niveau d’urgence',
              child: SpSelectField(
                value: urgency.label,
                icon: SpIcons.warning,
                iconColor: urgencyColor(urgency),
                semanticLabel: 'Niveau d’urgence',
                onTap: () => showUrgencySheet(
                  context,
                  selected: urgency,
                  onPick: viewModel.selectUrgency,
                ),
              ),
            ),
          ],
        ),
      ],
      SectionHead(
        title: 'Photos',
        trailing: Text(
          '${viewModel.photos.length} / ${NewRequestViewModel.maxPhotos} · 10 Mo max',
          style: SpText.tiny,
        ),
      ),
      PhotoGrid(
        photos: viewModel.photos,
        max: NewRequestViewModel.maxPhotos,
        onAdd: () => _pickSource(viewModel),
        onRemove: viewModel.removePhoto,
      ),
      if (_photoError case final error?)
        Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: HomeColors.error,
            ),
          ),
        ),
      if (_more) ...[
        const SectionHead(title: 'Accès au logement'),
        SpFieldSet(
          children: [
            SpField(
              label: 'Disponibilités pour la visite',
              help: 'Vous serez prévenu du rendez-vous avant l’intervention.',
              child: SpInput(
                controller: _availability,
                hint: 'En semaine, le matin',
                maxLength: 200,
              ),
            ),
          ],
        ),
      ] else
        SpTextButton(
          label: 'Ajouter des détails · 3 champs facultatifs',
          icon: SpIcons.addDetails,
          onPressed: () => setState(() => _more = true),
        ),
    ];
  }
}

class const _Alert() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SpColors.errorTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Icon(SpIcons.incident, size: 18, color: HomeColors.error),
          Expanded(
            child: Text.rich(
              const TextSpan(
                children: [
                  TextSpan(
                    text: 'Dégât des eaux ou risque immédiat ? ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: 'Coupez l’arrivée d’eau ou l’électricité si vous le pouvez, puis appelez directement l’agence ou les secours.',
                  ),
                ],
              ),
              style: TextStyle(
                fontSize: 12,
                height: 17 / 12,
                color: HomeColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
