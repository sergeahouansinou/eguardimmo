import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/underline_tabs.dart';
import '../../widgets/paged_display_list.dart';
import '../display/listings_display_specs.dart';
import '../models/listing.dart';
import '../models/listing_form_args.dart';
import '../models/listings_page.dart';
import '../viewmodels/listings_overview_viewmodel.dart';
import '../widgets/listing_kpis.dart';
import '../widgets/listing_tiles.dart';

class const ListingsHomeScreen({super.key}) extends StatefulWidget {
  @override
  State<ListingsHomeScreen> createState() => _ListingsHomeScreenState();
}

class _ListingsHomeScreenState() extends State<ListingsHomeScreen> {
  final ListDisplayController<ListingRow> _display = ListDisplayController(
    listingsDisplay,
  );
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    unawaited(_display.load().then((_) => _syncServer()));
    _display.addListener(_syncServer);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _display.removeListener(_syncServer);
    _display.dispose();
    super.dispose();
  }

  void _syncServer() {
    if (!mounted) return;
    final viewModel = context.read<ListingsOverviewViewModel>();
    final options = _display.options;
    final key = listingSortKeys[options.sortId] ?? 'created_at';
    final descending = !options.ascending;
    if (key != viewModel.query.sort ||
        descending != viewModel.query.descending) {
      unawaited(viewModel.setSort(key, descending: descending));
    }
    _debounce?.cancel();
    if (options.query.trim() != viewModel.query.search) {
      _debounce = Timer(
        const Duration(milliseconds: 400),
        () => unawaited(viewModel.setSearch(options.query)),
      );
    }
  }

  Future<void> _create() async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyListingForm,
      arguments: const ListingFormArgs(),
    );
    if (saved == true && mounted) {
      await context.read<ListingsOverviewViewModel>().load();
    }
  }

  Future<void> _open(Listing listing) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyListingItem,
      arguments: ResourceArgs(listing.id),
    );
    if (mounted) await context.read<ListingsOverviewViewModel>().load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ListingsOverviewViewModel>();
    final page = viewModel.state.dataOrNull;
    final view = viewModel.query.view;
    return SubPageScaffold(
      title: 'Annonces',
      fallbackRoute: RouteName.agencyVisitsHome,
      action: AppIconButton(
        icon: Icons.add_rounded,
        tooltip: 'Nouvelle annonce',
        onPressed: () => unawaited(_create()),
      ),
      bottom: UnderlineTabs(
        labels: [
          for (final entry in ListingView.values)
            page == null
                ? entry.label
                : '${entry.label} (${page.counts.of(entry)})',
        ],
        selectedIndex: ListingView.values.indexOf(view),
        onChanged: (index) =>
            unawaited(viewModel.setView(ListingView.values[index])),
      ),
      body: PagedDisplayList<ListingRow>(
        controller: _display,
        state: viewModel.state.map((data) => data.rows),
        onRefresh: viewModel.load,
        emptyMessage: viewModel.query.search.isNotEmpty
            ? 'Aucune annonce ne correspond à cette recherche.'
            : 'Aucune annonce dans cette vue.',
        noMatchMessage: 'Aucune annonce ne correspond à ces critères.',
        top: page == null ? null : ListingKpiStrip(kpis: page.kpis),
        footer: _footer(viewModel, page),
        itemBuilder: (context, row, mode) => ListingTile(
          row: row,
          mode: mode,
          onTap: () => unawaited(_open(row.listing)),
        ),
      ),
    );
  }

  Widget? _footer(ListingsOverviewViewModel viewModel, ListingsPage? page) {
    if (page == null || (!page.hasMore && viewModel.moreFailure == null)) {
      return null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.moreFailure case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.sm),
        ],
        Center(
          child: AppButton(
            label: 'Charger plus',
            style: AppButtonStyle.outline,
            loading: viewModel.loadingMore,
            onPressed: () => unawaited(viewModel.loadMore()),
          ),
        ),
      ],
    );
  }
}
