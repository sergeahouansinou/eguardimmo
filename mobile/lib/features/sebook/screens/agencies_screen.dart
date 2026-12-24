import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_sliver_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../models/agency.dart';
import '../services/agencies_service.dart';
import '../viewmodels/agencies_viewmodel.dart';
import '../widgets/agency/agency_row.dart';
import '../widgets/agency/agency_zone_select.dart';
import '../widgets/detail/detail_top_bar.dart';
import '../widgets/home/home_style.dart';
import '../widgets/home/home_toast.dart';
import '../widgets/public/lookup_sheet.dart';
import '../widgets/public/public_controls.dart';
import '../widgets/public/public_more_footer.dart';
import '../widgets/public/public_register.dart';
import '../widgets/public/public_search_field.dart';
import '../widgets/public/public_style.dart';

/// Écran 26 : annuaire des agences, recherche par nom et zone.
class const AgenciesScreen({super.key}) extends StatefulWidget {
  @override
  State<AgenciesScreen> createState() => _AgenciesScreenState();
}

class _AgenciesScreenState() extends State<AgenciesScreen> {
  static const _allZones = '';

  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickZone(AgenciesViewModel viewModel) async {
    await viewModel.loadZones();
    if (!mounted) return;
    final zones = viewModel.zones;
    if (zones == null) {
      showHomeToast(
        context,
        viewModel.zonesFailure ?? 'Les zones n’ont pas pu être chargées.',
        warning: true,
      );
      return;
    }
    final picked = await showLookupSheet(
      context,
      title: 'Zone',
      searchHint: 'Rechercher une zone',
      selectedId: viewModel.zone?.slug ?? _allZones,
      options: [
        const LookupOption(id: _allZones, title: 'Toutes'),
        for (final zone in zones) LookupOption(id: zone.slug, title: zone.name),
      ],
    );
    if (picked == null) return;
    viewModel.selectZone(
      zones.where((zone) => zone.slug == picked).firstOrNull,
    );
  }

  void _reset(AgenciesViewModel viewModel) {
    _search.clear();
    viewModel.reset();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgenciesViewModel>();
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DetailHeader(
              title: 'Nos agences',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: viewModel.load,
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        PublicLayout.gutter,
                        14,
                        PublicLayout.gutter,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PublicSearchField(
                              controller: _search,
                              hint: 'Rechercher par nom…',
                              label: 'Rechercher une agence par nom',
                              maxLength: AgenciesService.maxQueryLength,
                              onChanged: viewModel.search,
                            ),
                            const SizedBox(height: 22),
                            PublicSectionTitle(
                              title: _count(viewModel.state.dataOrNull),
                              rule: false,
                              minHeight: 26,
                              trailing: AgencyZoneSelect(
                                label: viewModel.zone?.name ?? 'Toute zone',
                                active: viewModel.zone != null,
                                onTap: () => _pickZone(viewModel),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                    ),
                    AsyncSliverBody<AgencyPage>(
                      skeleton: SkeletonKind.list,
                      state: viewModel.state,
                      onRetry: viewModel.load,
                      builder: (context, page) => page.items.isEmpty
                          ? SliverToBoxAdapter(
                              child: PublicEmpty(
                                icon: PublicIcons.emptyAgencies,
                                title: 'Aucune agence trouvée',
                                message: 'Modifiez votre recherche ou la zone choisie.',
                                actionLabel: 'Réinitialiser les filtres',
                                onAction: () => _reset(viewModel),
                              ),
                            )
                          : SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                PublicLayout.gutter,
                                0,
                                PublicLayout.gutter,
                                24,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 8,
                                  children: [
                                    PublicRegister(
                                      children: [
                                        for (final agency in page.items)
                                          AgencyRow(agency: agency),
                                      ],
                                    ),
                                    PublicMoreFooter(
                                      hasMore: page.hasMore,
                                      loading: viewModel.loadingMore,
                                      failure: viewModel.moreFailure,
                                      onMore: viewModel.loadMore,
                                    ),
                                  ],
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
    );
  }

  String _count(AgencyPage? page) {
    if (page == null) return 'Agences';
    final count = page.items.length;
    final more = page.hasMore ? '+' : '';
    return count == 1 && more.isEmpty ? '1 agence' : '$count$more agences';
  }
}
