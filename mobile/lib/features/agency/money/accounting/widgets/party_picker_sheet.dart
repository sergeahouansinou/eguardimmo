import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/ledger_refs.dart';
import '../models/sub_account.dart';
import '../services/accounting_service.dart';
import '../viewmodels/party_picker_viewmodel.dart';

typedef PartyChoice = ({PartyRef? party});

/// Choix d'un tiers du compte : la recherche est faite par le serveur.
/// `null` : feuille fermée sans choix ; `party: null` : tous les tiers.
Future<PartyChoice?> showPartyPicker(
  BuildContext context, {
  required AccountingService service,
  required String organization,
  required String account,
  required String currency,
}) => showAppSheet<PartyChoice>(
  context,
  builder: (_) => PartyPicker(
    service: service,
    organization: organization,
    account: account,
    currency: currency,
  ),
);

class const PartyPicker({
  super.key,
  required final AccountingService service,
  required final String organization,
  required final String account,
  required final String currency,
}) extends StatefulWidget {
  @override
  State<PartyPicker> createState() => _PartyPickerState();
}

class _PartyPickerState() extends State<PartyPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  late final PartyPickerViewModel _viewModel = PartyPickerViewModel(
    widget.service,
    widget.organization,
    widget.account,
    widget.currency,
  )..load();

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 350), () {
        if (mounted) unawaited(_viewModel.search(_search.text));
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => _content(context, _viewModel),
  );

  Widget _content(BuildContext context, PartyPickerViewModel viewModel) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Tiers', style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Rechercher',
          placeholder: 'Nom du locataire ou du propriétaire',
          controller: _search,
          textInputAction: TextInputAction.search,
          suffix: const Icon(Icons.search_rounded),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 320,
          child: AsyncBody<PartyBalancePage>(
            state: viewModel.state,
            onRetry: viewModel.load,
            skeleton: SkeletonKind.compact,
            isEmpty: (page) => page.items.isEmpty,
            emptyMessage: 'Aucun tiers ne correspond sur ce compte.',
            builder: (context, page) => ListView(
              children: [
                RuledGroup(
                  children: [
                    for (final item in page.items)
                      RegisterRow(
                        title: item.party.displayName,
                        amount: item.balance.text,
                        subtitle:
                            '${item.lines} ligne${item.lines > 1 ? 's' : ''}',
                        onTap: () =>
                            Navigator.of(context).pop((party: item.party)),
                      ),
                  ],
                ),
                if (page.hasMore) ...[
                  const SizedBox(height: AppSpacing.md),
                  const InlineMessage(
                    message: 'D’autres tiers existent : précisez le nom pour les afficher.',
                    tone: PillTone.info,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Tous les tiers',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => Navigator.of(context).pop((party: null)),
        ),
      ],
    );
  }
}
