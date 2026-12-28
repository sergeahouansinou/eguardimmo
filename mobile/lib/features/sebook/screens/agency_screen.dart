import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/services/phone_launcher.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/widgets/require_sign_in.dart';
import '../models/agency.dart';
import '../models/listing.dart';
import '../models/listing_requests.dart';
import '../viewmodels/agency_detail_viewmodel.dart';
import '../widgets/agency/agency_banner.dart';
import '../widgets/agency/agency_identity_card.dart';
import '../widgets/agency/agency_legal_section.dart';
import '../widgets/agency/agency_listing_row.dart';
import '../widgets/detail/detail_top_bar.dart';
import '../widgets/home/home_style.dart';
import '../widgets/home/home_toast.dart';
import '../widgets/home/post_action.dart';
import '../widgets/public/public_controls.dart';
import '../widgets/public/public_more_footer.dart';
import '../widgets/public/public_register.dart';
import '../widgets/public/public_style.dart';
import '../widgets/public/public_tabs.dart';
import '../widgets/review/report_sheet.dart';

/// Écran 27 : fiche d'une agence, ses informations et ses annonces par durée.
class const AgencyScreen({super.key}) extends StatelessWidget {
  Future<void> _report(BuildContext context, AgencyDetail agency) async {
    if (!await requireSignIn(context) || !context.mounted) return;
    await showAgencyReportSheet(context, agencyRef: agency.ref);
  }

  Future<void> _call(BuildContext context, String phone) async {
    final dialed = await context.read<PhoneLauncher>().call(phone);
    if (dialed) return;
    await Clipboard.setData(ClipboardData(text: phone));
    if (!context.mounted) return;
    showHomeToast(context, 'Numéro copié : $phone');
  }

  Future<void> _write(BuildContext context, AgencyDetail agency) async {
    final email = agency.email;
    if (email == null) return;
    final opened = await context.read<UrlOpener>().open(
      Uri(scheme: 'mailto', path: email),
    );
    if (opened || !context.mounted) return;
    showHomeToast(
      context,
      'Aucune application de messagerie disponible.',
      warning: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgencyDetailViewModel>();
    final agency = viewModel.state.dataOrNull;
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DetailHeader(
              title: 'Agence',
              onBack: () => Navigator.of(context).maybePop(),
              actions: [
                if (agency == null)
                  const SizedBox(width: 44)
                else
                  PostAction(
                    icon: PublicIcons.report,
                    label: 'Signaler cette agence',
                    semanticLabel: 'Signaler cette agence',
                    color: HomeColors.error,
                    onTap: () => _report(context, agency),
                  ),
              ],
            ),
            Expanded(
              child: AsyncBody<AgencyDetail>(
                state: viewModel.state,
                onRetry: viewModel.load,
                skeleton: SkeletonKind.detail,
                builder: (context, agency) => RefreshIndicator(
                  onRefresh: viewModel.load,
                  child: _Content(
                    agency: agency,
                    viewModel: viewModel,
                    onCall: agency.phone == null
                        ? null
                        : () => _call(context, agency.phone!),
                    onWrite: agency.email == null
                        ? null
                        : () => _write(context, agency),
                    onReport: () => _report(context, agency),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Content({
  required final AgencyDetail agency,
  required final AgencyDetailViewModel viewModel,
  required final VoidCallback? onCall,
  required final VoidCallback? onWrite,
  required final VoidCallback onReport,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final page = viewModel.page;
    return ListView(
      padding: EdgeInsets.only(
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Stack(
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: AgencyBanner.height,
              child: AgencyBanner(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PublicLayout.gutter,
                AgencyBanner.height - 26,
                PublicLayout.gutter,
                0,
              ),
              child: AgencyIdentityCard(
                agency: agency,
                onCall: onCall,
                onWrite: onWrite,
                onReviews: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyReviews,
                  arguments: ItemArgs(
                    ListingReviewsRequest(
                      ref: agency.ref,
                      title: agency.name,
                      agency: true,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        AgencyLegalSection(agency: agency),
        const SizedBox(height: 12),
        PublicTabs(
          labels: [for (final tab in AgencyTab.values) tab.label],
          selected: viewModel.tab.index,
          onSelected: (index) => viewModel.selectTab(AgencyTab.values[index]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PublicLayout.gutter,
            vertical: 10,
          ),
          child: _Listings(viewModel: viewModel, page: page),
        ),
        Center(
          child: PublicTextAction(
            label: 'Signaler cette agence',
            fontSize: 13,
            color: HomeColors.error,
            onTap: onReport,
          ),
        ),
      ],
    );
  }
}

class const _Listings({
  required final AgencyDetailViewModel viewModel,
  required final ListingPage? page,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final current = page;
    if (current == null) {
      final failure = viewModel.listingsFailure;
      if (failure != null) {
        return PublicEmpty(
          icon: PublicIcons.emptyListings,
          title: 'Annonces indisponibles',
          message: failure,
          actionLabel: 'Réessayer',
          onAction: viewModel.reloadListings,
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Semantics(
            label: 'Chargement des annonces',
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (current.items.isEmpty) {
      return const PublicEmpty(
        icon: PublicIcons.emptyListings,
        title: 'Aucune annonce trouvée',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PublicRegister(
          children: [
            for (final listing in current.items)
              AgencyListingRow(key: ValueKey(listing.ref), listing: listing),
          ],
        ),
        PublicMoreFooter(
          hasMore: current.hasMore,
          loading: viewModel.loadingMore,
          failure: viewModel.listingsFailure,
          onMore: viewModel.loadMore,
        ),
      ],
    );
  }
}
