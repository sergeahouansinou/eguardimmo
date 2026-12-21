import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../widgets/save_reporting.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../models/listing_form_args.dart';
import '../viewmodels/listing_viewmodel.dart';
import '../widgets/listing_facts.dart';

class const ListingDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState()
    extends State<ListingDetailScreen>
    with SaveReporting<ListingDetailScreen> {
  Future<void> _publish(ListingViewModel viewModel, Listing listing) => report(
    viewModel.publish,
    listing.isArchived ? 'Annonce republiée.' : 'Annonce publiée.',
  );

  Future<void> _archive(ListingViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Archiver cette annonce ?',
      message:
          'Elle disparaît de la recherche. Les réservations existantes sont '
          'conservées et vous pourrez la republier.',
      confirmLabel: 'Archiver',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !mounted) return;
    await report(viewModel.archive, 'Annonce archivée.');
  }

  Future<void> _edit(ListingViewModel viewModel, Listing listing) async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyListingForm,
      arguments: ListingFormArgs(listing: listing),
    );
    if (saved == true && mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ListingViewModel>();
    final listing = viewModel.state.dataOrNull;
    final disabled = viewModel.busy || viewModel.state.isLoading;
    return SubPageScaffold(
      title: 'Annonce',
      fallbackRoute: RouteName.agencyListingsHome,
      footer: listing != null && listing.canPublish
          ? AppButton(
              label: listing.isArchived ? 'Republier' : 'Publier',
              expanded: true,
              loading: viewModel.busy,
              onPressed: disabled
                  ? null
                  : () => unawaited(_publish(viewModel, listing)),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<Listing>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, listing) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              ListingHeadline(listing: listing),
              const SizedBox(height: AppSpacing.lg),
              if (writeError case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (listing.canPublish && !listing.isComplete) ...[
                InlineMessage(
                  message:
                      'Pour publier, renseignez '
                      '${MissingField.sentence(listing.missingForPublication)}.',
                  tone: PillTone.warning,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              const SectionLabel(title: 'Caractéristiques'),
              ListingFacts(listing: listing),
              if (listing.description case final text?
                  when text.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.section),
                ListingTextBlock(title: 'Description', text: text.trim()),
              ],
              if (listing.amenities.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.section),
                ListingTextBlock(
                  title: 'Équipements',
                  text: listing.amenities.map((a) => a.label).join(', '),
                ),
              ],
              const SizedBox(height: AppSpacing.section),
              ActionRow(
                alignment: WrapAlignment.start,
                children: [
                  if (!listing.isArchived)
                    AppButton(
                      label: 'Modifier',
                      style: AppButtonStyle.ghost,
                      onPressed: disabled
                          ? null
                          : () => unawaited(_edit(viewModel, listing)),
                    ),
                  if (listing.isPublished)
                    AppButton(
                      label: 'Voir l’annonce publique',
                      style: AppButtonStyle.ghost,
                      onPressed: () => unawaited(
                        Navigator.pushNamed<Object?>(
                          context,
                          RouteName.listing,
                          arguments: ListingArgs(listing.publicRef),
                        ),
                      ),
                    ),
                  if (!listing.isArchived)
                    AppButton(
                      label: 'Archiver',
                      style: AppButtonStyle.ghost,
                      onPressed: disabled
                          ? null
                          : () => unawaited(_archive(viewModel)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
