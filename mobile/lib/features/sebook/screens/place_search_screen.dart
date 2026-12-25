import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/place.dart';
import '../models/place_search_result.dart';
import '../viewmodels/map_viewmodel.dart';
import '../viewmodels/place_search_viewmodel.dart';
import '../widgets/home/home_style.dart';
import '../widgets/map/map_style.dart';
import '../widgets/map/place_search_parts.dart';

/// Recherche d'une ville ou d'un code postal en plein écran ; renvoie le lieu
/// choisi, ou « autour de moi », à la carte qui l'a ouverte.
class const PlaceSearchScreen({super.key}) extends StatefulWidget {
  @override
  State<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState() extends State<PlaceSearchScreen> {
  static const _shortHint =
      'Saisissez au moins ${PlaceSearchViewModel.minLength} caractères pour localiser une ville.';
  static const _emptyHint =
      'Tapez une ville ou un code postal pour la localiser sur la carte.';

  final _field = TextEditingController();
  late final List<String> _nearby = context
      .read<MapViewModel>()
      .page
      .cityNames
      .take(5)
      .toList();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  String get _typed => _field.text.trim();

  bool get _ready => _typed.length >= PlaceSearchViewModel.minLength;

  void _changed(String text) {
    setState(() {});
    context.read<PlaceSearchViewModel>().onChanged(text);
  }

  void _clear() {
    _field.clear();
    _changed('');
  }

  void _pickNearby(String name) {
    _field.value = TextEditingValue(
      text: name,
      selection: TextSelection.collapsed(offset: name.length),
    );
    _changed(name);
  }

  void _submit() {
    final search = context.read<PlaceSearchViewModel>();
    if (search.status == PlaceSearchStatus.results &&
        search.places.isNotEmpty) {
      Navigator.pop<PlaceSearchResult>(
        context,
        ChosenPlace(search.places.first),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<PlaceSearchViewModel>();
    return Scaffold(
      backgroundColor: HomeColors.card,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(
              controller: _field,
              onChanged: _changed,
              onClear: _clear,
              onSubmitted: _submit,
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                child: _ready ? _results(search) : _hint(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hint() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AroundMeRow(
        onTap: () =>
            Navigator.pop<PlaceSearchResult>(context, const AroundMe()),
      ),
      PlaceEmptyState(
        icon: HomeIcons.search,
        message: _typed.isEmpty ? _emptyHint : _shortHint,
        padding: const EdgeInsets.fromLTRB(32, 28, 32, 16),
      ),
      if (_nearby.isNotEmpty) NearbyCities(names: _nearby, onPick: _pickNearby),
    ],
  );

  Widget _results(PlaceSearchViewModel search) {
    final places = search.places;
    switch (search.status) {
      case PlaceSearchStatus.failed:
        return PlaceEmptyState(
          icon: HomeIcons.report,
          error: true,
          title: 'Recherche impossible',
          message: search.failure ?? 'Recherche de lieux indisponible.',
          action: TextButton(
            onPressed: search.retry,
            child: const Text('Réessayer'),
          ),
        );
      case PlaceSearchStatus.results when places.isEmpty:
        return const PlaceEmptyState(
          icon: HomeIcons.pin,
          title: 'Aucune suggestion',
          message: 'Essayez avec un autre terme.',
        );
      case PlaceSearchStatus.idle:
      case PlaceSearchStatus.loading:
      case PlaceSearchStatus.results:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (search.status != PlaceSearchStatus.results)
              Semantics(
                label: 'Recherche de lieux en cours',
                child: const LinearProgressIndicator(minHeight: 2),
              ),
            if (places.isNotEmpty)
              PlaceResultList(
                places: places,
                query: _typed,
                onPick: (Place place) => Navigator.pop<PlaceSearchResult>(
                  context,
                  ChosenPlace(place),
                ),
              ),
          ],
        );
    }
  }
}

class const _Header({
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  required final VoidCallback onClear,
  required final VoidCallback onSubmitted,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: MapColors.handle)),
    ),
    child: SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.only(left: 4, right: 12),
        child: Row(
          spacing: 4,
          children: [
            Tooltip(
              message: 'Retour à la carte',
              child: Semantics(
                button: true,
                label: 'Retour à la carte',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.maybePop(context),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      MapIcons.back,
                      size: 22,
                      color: HomeColors.accent,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: HomeColors.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: HomeColors.control),
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Semantics(
                        textField: true,
                        label: 'Rechercher une ville ou un code postal',
                        child: TextField(
                          controller: controller,
                          autofocus: true,
                          onChanged: onChanged,
                          onSubmitted: (_) => onSubmitted(),
                          textInputAction: TextInputAction.search,
                          maxLength: PlaceSearchViewModel.maxLength,
                          style: TextStyle(
                            fontSize: 15,
                            height: 20 / 15,
                            color: HomeColors.text,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Rechercher une ville ou un code postal',
                            semanticCounterText: '',
                            counterText: '',
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                            hintStyle: TextStyle(color: HomeColors.muted),
                          ),
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => controller.text.isEmpty
                          ? const SizedBox.shrink()
                          : Tooltip(
                              message: 'Effacer la recherche',
                              child: Semantics(
                                button: true,
                                label: 'Effacer la recherche',
                                excludeSemantics: true,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: onClear,
                                  child: SizedBox(
                                    width: 32,
                                    height: 38,
                                    child: Icon(
                                      MapIcons.clear,
                                      size: 20,
                                      color: HomeColors.muted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
