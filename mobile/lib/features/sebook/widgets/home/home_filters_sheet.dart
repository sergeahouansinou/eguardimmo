import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../models/amenity.dart';
import '../../models/listing_enums.dart';
import '../../models/listing_filters.dart';
import '../../models/place.dart';
import '../../services/marketplace_service.dart';
import '../../viewmodels/place_search_viewmodel.dart';
import 'home_category_chips.dart';
import 'home_filter_parts.dart';
import 'home_select.dart';
import 'home_sheet.dart';
import 'home_style.dart';

/// Ouvre « Filtrer les annonces » ; renvoie les filtres choisis, ou null si la
/// feuille est fermée sans appliquer.
Future<ListingFilters?> showHomeFiltersSheet(
  BuildContext context, {
  required ListingFilters initial,
}) {
  final search = context.read<PlaceSearchViewModel>()..clear();
  return showHomeSheet<ListingFilters>(
    context,
    builder: (_) => ChangeNotifierProvider<PlaceSearchViewModel>.value(
      value: search,
      child: HomeFiltersSheet(initial: initial),
    ),
  ).whenComplete(search.clear);
}

const _amenityIds = [
  'wifi',
  'kitchen',
  'washer',
  'dishwasher',
  'air_conditioning',
  'heating',
  'parking',
  'elevator',
  'balcony',
  'terrace',
  'garden',
  'pool',
  'tv',
  'workspace',
  'pets_allowed',
  'step_free_access',
];

class const HomeFiltersSheet({super.key, required final ListingFilters initial})
    extends StatefulWidget {
  @override
  State<HomeFiltersSheet> createState() => _HomeFiltersSheetState();
}

class _HomeFiltersSheetState() extends State<HomeFiltersSheet> {
  static const _guestsMax = 50;

  late ListingFilters _filters = widget.initial;
  late final _query = TextEditingController(text: widget.initial.query ?? '');
  final _place = TextEditingController();
  late final _min = TextEditingController(
    text: widget.initial.minPriceMajor?.toString() ?? '',
  );
  late final _max = TextEditingController(
    text: widget.initial.maxPriceMajor?.toString() ?? '',
  );
  bool _searching = false;
  Timer? _countTimer;
  CancelToken? _countRequest;
  int? _count;

  ListingFilters get _draft => _filters;

  set _draft(ListingFilters value) {
    _filters = value;
    _scheduleCount();
  }

  @override
  void initState() {
    super.initState();
    _scheduleCount();
  }

  void _scheduleCount() {
    _countTimer?.cancel();
    _countRequest?.cancel();
    _count = null;
    if (_priceInvalid) return;
    _countTimer = Timer(const Duration(milliseconds: 350), _loadCount);
  }

  Future<void> _loadCount() async {
    final token = _countRequest = CancelToken();
    try {
      final count = await context.read<MarketplaceService>().countListings(
        _filters,
        cancelToken: token,
      );
      if (mounted && !token.isCancelled) setState(() => _count = count);
    } on Object {
      if (mounted && !token.isCancelled) setState(() => _count = null);
    }
  }

  @override
  void dispose() {
    _countTimer?.cancel();
    _countRequest?.cancel();
    _query.dispose();
    _place.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  bool get _priceInvalid {
    final min = _draft.minPriceMajor;
    final max = _draft.maxPriceMajor;
    return min != null && max != null && min > max;
  }

  void _reset() {
    _query.clear();
    _place.clear();
    _min.clear();
    _max.clear();
    context.read<PlaceSearchViewModel>().clear();
    setState(() {
      _searching = false;
      _draft = ListingFilters.empty;
    });
  }

  void _onPlaceChanged(String text) {
    setState(() => _searching = text.trim().isNotEmpty);
    context.read<PlaceSearchViewModel>().onChanged(text);
  }

  void _pickPlace(Place place) {
    context.read<PlaceSearchViewModel>().clear();
    _place.clear();
    setState(() {
      _searching = false;
      _draft = _draft.copyWith(place: place);
    });
    FocusScope.of(context).unfocus();
  }

  void _toggleAmenity(String id) {
    final next = {..._draft.amenities};
    if (!next.remove(id)) next.add(id);
    setState(() => _draft = _draft.copyWith(amenities: next));
  }

  String get _applyLabel {
    if (_priceInvalid) return 'Corrigez la fourchette de prix';
    return switch (_count) {
      null => 'Afficher les annonces',
      0 => 'Aucune annonce',
      1 => 'Afficher 1 annonce',
      final count => 'Afficher $count annonces',
    };
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<PlaceSearchViewModel>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 22, 6, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Filtrer les annonces',
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: FilterTextAction(
                    label: 'Réinitialiser',
                    color: HomeColors.error,
                    onTap: _reset,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Fermer',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      HomeIcons.close,
                      size: 22,
                      color: HomeColors.text2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: HomeColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: EgBrightness.pick(
                    const Color(0xFFDDE4E5),
                    EgTokens.darkBorderDefault,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilterRow(
                      label: 'Recherche',
                      child: FilterInput(
                        controller: _query,
                        hint: 'Titre de l’annonce…',
                        label: 'Recherche',
                        maxLength: 80,
                        onChanged: (value) => setState(
                          () => _draft = _draft.copyWith(
                            query: value.trim().isEmpty ? null : value.trim(),
                          ),
                        ),
                      ),
                    ),
                    const FilterHairline(),
                    FilterRow(
                      label: 'Ville',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_draft.place != null)
                            FilterPlaceTag(
                              place: _draft.place!,
                              onClear: () => setState(
                                () => _draft = _draft.copyWith(place: null),
                              ),
                            ),
                          FilterInput(
                            controller: _place,
                            hint: 'Ville ou code postal',
                            label: 'Ville',
                            maxLength: PlaceSearchViewModel.maxLength,
                            onChanged: _onPlaceChanged,
                          ),
                        ],
                      ),
                    ),
                    if (_searching)
                      FilterSuggestions(search: search, onPick: _pickPlace),
                    const FilterHairline(),
                    FilterPriceRow(
                      min: _min,
                      max: _max,
                      invalid: _priceInvalid,
                      onMin: (value) => setState(
                        () => _draft = _draft.copyWith(
                          minPriceMajor: int.tryParse(value),
                        ),
                      ),
                      onMax: (value) => setState(
                        () => _draft = _draft.copyWith(
                          maxPriceMajor: int.tryParse(value),
                        ),
                      ),
                    ),
                    const FilterHairline(),
                    FilterChipsRow(
                      label: 'Type d’annonce',
                      chips: [
                        HomeChoiceChip(
                          label: 'Tous',
                          selected: _draft.kind == null,
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(kind: null),
                          ),
                        ),
                        for (final kind in [
                          ListingKind.longTerm,
                          ListingKind.shortStay,
                        ])
                          HomeChoiceChip(
                            label: kind.label,
                            selected: _draft.kind == kind,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(kind: kind),
                            ),
                          ),
                      ],
                    ),
                    const FilterHairline(),
                    FilterRow(
                      label: 'Catégorie',
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: HomeSelect(
                          label: 'Catégorie',
                          options: [
                            'Toutes',
                            for (final category in ListingCategory.values)
                              category.singular,
                          ],
                          selected: switch (_draft.category) {
                            null => 0,
                            final value =>
                              ListingCategory.values.indexOf(value) + 1,
                          },
                          onSelected: (index) => setState(
                            () => _draft = _draft.copyWith(
                              category: index == 0
                                  ? null
                                  : ListingCategory.values[index - 1],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const FilterHairline(),
                    FilterGuestsRow(
                      guests: _draft.guests ?? 1,
                      onLess: () => setState(() {
                        final current = _draft.guests ?? 1;
                        _draft = _draft.copyWith(
                          guests: current <= 1 ? null : current - 1,
                        );
                      }),
                      onMore: () => setState(() {
                        final current = _draft.guests ?? 1;
                        _draft = _draft.copyWith(
                          guests: current >= _guestsMax
                              ? _guestsMax
                              : current + 1,
                        );
                      }),
                    ),
                    const FilterHairline(),
                    FilterChipsRow(
                      label: 'Équipements',
                      chips: [
                        for (final id in _amenityIds)
                          HomeChoiceChip(
                            label: Amenities.label(id),
                            selected: _draft.amenities.contains(id),
                            onTap: () => _toggleAmenity(id),
                          ),
                      ],
                    ),
                    const FilterHairline(),
                    FilterRow(
                      label: 'Trier par',
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: HomeSelect(
                          label: 'Trier par',
                          options: [
                            for (final sort in ListingSort.values) sort.label,
                          ],
                          selected: ListingSort.values.indexOf(_draft.sort),
                          onSelected: (index) => setState(
                            () => _draft = _draft.copyWith(
                              sort: ListingSort.values[index],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: HomeColors.line)),
          ),
          child: FilterApplyButton(
            label: _applyLabel,
            enabled: !_priceInvalid && _count != 0,
            onTap: () => Navigator.of(context).pop(_draft),
          ),
        ),
      ],
    );
  }
}
