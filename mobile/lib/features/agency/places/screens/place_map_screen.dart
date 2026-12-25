import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../properties/models/property.dart';
import '../../properties/viewmodels/properties_list_viewmodel.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_extra_icons.dart';
import '../../units/widgets/ag_notice.dart';
import '../models/place_draft.dart';
import '../models/place_suggestion.dart';
import '../widgets/place_form_parts.dart';
import '../widgets/place_map.dart';
import '../widgets/place_picked_sheet.dart';
import '../widgets/place_suggestions_list.dart';

class const PlaceMapScreen({super.key, required final PlaceDraft draft})
    extends StatefulWidget {
  @override
  State<PlaceMapScreen> createState() => _PlaceMapScreenState();
}

class _PlaceMapScreenState() extends State<PlaceMapScreen> {
  static const _start = Offset(.46, .40);

  late PlaceDraft _draft = widget.draft;
  late final _name = TextEditingController(text: widget.draft.name);
  final _query = TextEditingController();
  Offset _pin = _start;
  bool _sheetOpen = true;
  bool _tried = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _query.dispose();
    super.dispose();
  }

  void _pick(PlaceSuggestion suggestion) {
    _query.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _draft = _draft.copyWith(
        city: suggestion.city,
        postalCode: suggestion.postalCode,
        country: suggestion.country,
      );
      _pin = const Offset(.5, .42);
      _sheetOpen = true;
    });
  }

  void _use() {
    setState(() => _tried = true);
    if (_name.text.trim().isEmpty) return;
    Navigator.of(context).pop(_draft.copyWith(name: _name.text.trim()));
  }

  Future<void> _manual() async {
    final result = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlaceManualAddress,
      arguments: PlaceAddressArgs(
        _draft.copyWith(name: _name.text),
        fromMap: true,
      ),
    );
    if (result is PlaceDraft && mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final places =
        context.watch<PropertiesListViewModel>().state.dataOrNull?.items ??
        const <PropertySummary>[];
    final suggestions = PlaceSuggestion.search(places, _query.text);
    final searching =
        _query.text.trim().length >= PlaceSuggestion.minQueryLength;
    final nameError = _tried && _name.text.trim().isEmpty
        ? 'Ce champ est requis'
        : null;
    return AgSubPage(
      title: 'Adresse sur la carte',
      actions: [
        PlaceHeaderAction(
          label: 'Saisir',
          icon: AgExtraIcons.edit,
          onPressed: _manual,
        ),
      ],
      body: Stack(
        fit: StackFit.expand,
        children: [
          PlaceMapCanvas(
            layout: PlaceMapLayout.picker,
            pin: _pin,
            semanticLabel: 'Carte : touchez pour placer le repère',
            onPick: (point) => setState(() {
              _pin = Offset(point.dx.clamp(.04, .96), point.dy.clamp(.08, .96));
              _sheetOpen = true;
            }),
          ),
          Positioned(
            left: 10,
            right: 10,
            top: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                AgSearchField(
                  controller: _query,
                  hint: 'Recherchez l’adresse ici',
                  semanticLabel: 'Rechercher une adresse',
                  onChanged: (_) => setState(() {}),
                ),
                if (searching)
                  PlaceSuggestionsList(
                    suggestions: suggestions,
                    onPick: _pick,
                    onManual: _manual,
                  ),
              ],
            ),
          ),
          if (_sheetOpen)
            Positioned(
              left: 10,
              right: 10,
              bottom: 18,
              child: PlacePickedSheet(
                draft: _draft,
                name: _name,
                nameError: nameError,
                onClose: () => setState(() => _sheetOpen = false),
                onUse: _use,
              ),
            )
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Center(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _sheetOpen = true),
                  icon: const Icon(AgExtraIcons.mapPin, size: 18),
                  label: Text('Voir l’adresse choisie', style: AgText.link),
                ),
              ),
            ),
          Positioned(
            right: 12,
            bottom: _sheetOpen ? 372 : 24,
            child: Semantics(
              button: true,
              label: 'Ma position',
              excludeSemantics: true,
              child: Material(
                color: AgColors.accentFill,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => showAgNotice(
                    context,
                    'Position indisponible : saisissez l’adresse ou touchez la carte.',
                    error: true,
                  ),
                  child: const SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      AgExtraIcons.crosshair,
                      size: 22,
                      color: AgColors.onAccent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
