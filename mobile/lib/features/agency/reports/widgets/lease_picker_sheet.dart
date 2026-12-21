import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../models/portfolio.dart';
import '../services/attestations_service.dart';
import '../viewmodels/lease_search_viewmodel.dart';

/// La feuille se pose au-dessus du navigateur racine, hors des providers de
/// l'écran : le service et l'organisation lui sont donc passés.
Future<AgencyLease?> showLeaseSheet(
  BuildContext context, {
  required AttestationsService service,
  required String organization,
}) => showAppSheet<AgencyLease>(
  context,
  builder: (_) =>
      LeasePickerSheet(service: service, organization: organization),
);

class const LeasePickerSheet({
  super.key,
  required final AttestationsService service,
  required final String organization,
}) extends StatefulWidget {
  static const searchDelay = Duration(milliseconds: 350);

  @override
  State<LeasePickerSheet> createState() => _LeasePickerSheetState();
}

class _LeasePickerSheetState() extends State<LeasePickerSheet> {
  late final LeaseSearchViewModel _search = LeaseSearchViewModel(
    widget.service,
    widget.organization,
  );
  final _query = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    unawaited(_search.load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onQuery(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      LeasePickerSheet.searchDelay,
      () => unawaited(_search.search(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Choisir un bail', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _query,
          onChanged: _onQuery,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Référence, locataire ou lot',
            prefixIcon: Icon(Icons.search_rounded, size: AppSpacing.icon),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ListenableBuilder(
          listenable: _search,
          builder: (context, _) => _Results(
            state: _search.state,
            onRetry: () => _search.search(_query.text),
          ),
        ),
      ],
    );
  }
}

class const _Results({
  required final LoadState<LeaseSearch> state,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final data = state.dataOrNull;
    if (data == null) {
      return switch (state) {
        Failed<LeaseSearch>(:final message) => SizedBox(
          height: 200,
          child: StateMessage(
            message: message,
            actionLabel: 'Réessayer',
            onAction: onRetry,
          ),
        ),
        _ => const SizedBox(
          height: 200,
          child: Skeleton(kind: SkeletonKind.compact, bare: true),
        ),
      };
    }
    if (data.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          'Aucun bail ne correspond à cette recherche.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final lease in data.items)
          InkWell(
            onTap: () => Navigator.of(context).pop(lease),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.control),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${lease.reference} · ${lease.phase.label}',
                      style: theme.textTheme.bodyLarge,
                    ),
                    Text(
                      [
                        ?lease.unitLabel,
                        if (lease.tenantNames.isNotEmpty)
                          lease.tenantNames.join(', '),
                      ].join(' · '),
                      style: muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (data.hasMore)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              'Liste partielle : précisez votre recherche pour voir les autres baux.',
              style: muted,
            ),
          ),
      ],
    );
  }
}
