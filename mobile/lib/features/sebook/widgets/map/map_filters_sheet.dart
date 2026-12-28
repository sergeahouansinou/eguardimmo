import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../models/amenity.dart';
import '../../models/listing_enums.dart';
import '../../models/listing_filters.dart';
import '../home/home_filter_parts.dart';
import '../home/home_select.dart';
import '../home/home_style.dart';
import 'map_filter_parts.dart';
import 'map_sheet.dart';

typedef ZoneCounter = Future<int?> Function(
  ListingFilters draft,
  CancelToken cancelToken,
);

/// Ouvre « Filtrer les annonces » sur la carte ; renvoie les filtres choisis,
/// ou null si la feuille est fermée sans appliquer.
Future<ListingFilters?> showMapFiltersSheet(
  BuildContext context, {
  required ListingFilters initial,
  required int? initialCount,
  required ZoneCounter counter,
}) => showMapSheet<ListingFilters>(
  context,
  builder: (_) => MapFiltersSheet(
    initial: initial,
    initialCount: initialCount,
    counter: counter,
  ),
);

/// Nombre de filtres actifs pour la pastille du bouton et le message.
int mapFilterCount(ListingFilters filters) =>
    (filters.kind == null ? 0 : 1) +
    (filters.category == null ? 0 : 1) +
    (filters.minPriceMajor == null && filters.maxPriceMajor == null ? 0 : 1) +
    (filters.amenities.isEmpty ? 0 : 1) +
    (filters.guests == null ? 0 : 1);

class const MapFiltersSheet({
  super.key,
  required final ListingFilters initial,
  required final int? initialCount,
  required final ZoneCounter counter,
}) extends StatefulWidget {
  static const amenityIds = [
    'wifi',
    'parking',
    'balcony',
    'garden',
    'elevator',
    'pets_allowed',
  ];
  static const guestsMax = 50;

  @override
  State<MapFiltersSheet> createState() => _MapFiltersSheetState();
}

class _MapFiltersSheetState() extends State<MapFiltersSheet> {
  late ListingFilters _draft = widget.initial;
  late final _min = TextEditingController(
    text: widget.initial.minPriceMajor?.toString() ?? '',
  );
  late final _max = TextEditingController(
    text: widget.initial.maxPriceMajor?.toString() ?? '',
  );
  late int? _count = widget.initialCount;
  Timer? _timer;
  CancelToken? _request;

  bool get _priceInvalid {
    final min = _draft.minPriceMajor;
    final max = _draft.maxPriceMajor;
    return min != null && min > 0 && max != null && max > 0 && min >= max;
  }

  String get _applyLabel {
    final word = switch (_count) {
      null => null,
      0 => 'Aucun bien',
      1 => '1 bien',
      final count => '$count biens',
    };
    return word == null
        ? 'Appliquer les filtres'
        : 'Appliquer les filtres · $word';
  }

  void _change(ListingFilters draft) {
    setState(() => _draft = draft);
    _timer?.cancel();
    _request?.cancel();
    if (_priceInvalid) return;
    _timer = Timer(const Duration(milliseconds: 350), _refreshCount);
  }

  Future<void> _refreshCount() async {
    final token = _request = CancelToken();
    try {
      final count = await widget.counter(_draft, token);
      if (mounted && !token.isCancelled) setState(() => _count = count);
    } on Object {
      if (mounted && !token.isCancelled) setState(() => _count = null);
    }
  }

  void _reset() {
    _min.clear();
    _max.clear();
    _change(ListingFilters.empty);
  }

  void _toggleAmenity(String id) {
    final next = {..._draft.amenities};
    if (!next.remove(id)) next.add(id);
    _change(_draft.copyWith(amenities: next));
  }

  void _stepGuests(int delta) {
    final next = ((_draft.guests ?? 1) + delta).clamp(
      1,
      MapFiltersSheet.guestsMax,
    );
    _change(_draft.copyWith(guests: next <= 1 ? null : next));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _request?.cancel();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  'Filtrer les annonces',
                  style: TextStyle(
                    fontSize: 17,
                    height: 24 / 17,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
              ),
              FilterTextAction(
                label: 'Réinitialiser',
                color: HomeColors.error,
                onTap: _reset,
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                MapFilterGroup(
                  children: [
                    MapChipsField(
                      label: 'Type d’annonce',
                      chips: [
                        MapChoiceChip(
                          label: 'Tous',
                          selected: _draft.kind == null,
                          onTap: () => _change(_draft.copyWith(kind: null)),
                        ),
                        for (final kind in [
                          ListingKind.longTerm,
                          ListingKind.shortStay,
                        ])
                          MapChoiceChip(
                            label: kind.label,
                            selected: _draft.kind == kind,
                            onTap: () => _change(_draft.copyWith(kind: kind)),
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: FilterRow(
                        label: 'Type de bien',
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: HomeSelect(
                            label: 'Type de bien',
                            options: [
                              'Tous',
                              for (final category in ListingCategory.values)
                                category.singular,
                            ],
                            selected: switch (_draft.category) {
                              null => 0,
                              final value =>
                                ListingCategory.values.indexOf(value) + 1,
                            },
                            onSelected: (index) => _change(
                              _draft.copyWith(
                                category: index == 0
                                    ? null
                                    : ListingCategory.values[index - 1],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    MapPriceField(
                      min: _min,
                      max: _max,
                      invalid: _priceInvalid,
                      onMin: (value) => _change(
                        _draft.copyWith(minPriceMajor: int.tryParse(value)),
                      ),
                      onMax: (value) => _change(
                        _draft.copyWith(maxPriceMajor: int.tryParse(value)),
                      ),
                    ),
                    MapChipsField(
                      label: 'Équipements',
                      chips: [
                        for (final id in MapFiltersSheet.amenityIds)
                          MapChoiceChip(
                            label: Amenities.label(id),
                            selected: _draft.amenities.contains(id),
                            onTap: () => _toggleAmenity(id),
                          ),
                      ],
                    ),
                  ],
                ),
                MapGuestsRow(
                  guests: _draft.guests ?? 1,
                  onLess: () => _stepGuests(-1),
                  onMore: () => _stepGuests(1),
                ),
                FilterApplyButton(
                  label: _applyLabel,
                  enabled: !_priceInvalid,
                  onTap: () => Navigator.of(context).pop(_draft),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
