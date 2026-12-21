import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../models/place.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../viewmodels/place_search_viewmodel.dart';
import '../widgets/home/home_header.dart';
import '../widgets/home/home_search_field.dart';
import '../widgets/home/home_style.dart';
import '../widgets/place_suggestions.dart';

/// Onglet Explorer : recherche d'un lieu puis ouverture de ses annonces. La
/// carte interactive n'est pas livrée : aucun fond de carte n'est dessiné.
class const MapScreen({super.key}) extends StatefulWidget {
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState() extends State<MapScreen> {
  final _controller = TextEditingController();
  bool _typing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    setState(() => _typing = text.trim().isNotEmpty);
    context.read<PlaceSearchViewModel>().onChanged(text);
  }

  void _pick(Place place) {
    context.read<PlaceSearchViewModel>().clear();
    _controller.clear();
    setState(() => _typing = false);
    FocusScope.of(context).unfocus();
    unawaited(context.read<ExploreViewModel>().selectPlace(place));
    RouterManager.go(Navigator.of(context), RouteName.listings);
  }

  void _submit() {
    final search = context.read<PlaceSearchViewModel>();
    if (search.status == PlaceSearchStatus.results &&
        search.places.isNotEmpty) {
      _pick(search.places.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<PlaceSearchViewModel>();
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeHeader(subtitle: 'Explorer par lieu'),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HomeLayout.headerGutter,
                6,
                HomeLayout.headerGutter,
                10,
              ),
              child: HomeSearchField(
                controller: _controller,
                onChanged: _onChanged,
                onSubmitted: _submit,
              ),
            ),
            Expanded(
              child: _typing
                  ? SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom,
                      ),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: PlaceSuggestions(
                        status: search.status,
                        places: search.places,
                        failure: search.failure,
                        onSelected: _pick,
                        onRetry: search.retry,
                      ),
                    )
                  : const _Hint(),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Hint() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Icon(HomeIcons.pin, size: 40, color: HomeColors.accentDark),
            Text(
              'Où cherchez-vous ?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 24 / 16,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
              ),
            ),
            Text(
              'Saisissez une ville ou un code postal pour afficher les annonces qui s’y trouvent.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 20 / 13,
                color: HomeColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
