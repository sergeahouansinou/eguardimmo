import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/state/load_state.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/lease_info.dart';
import '../viewmodels/lease_search_viewmodel.dart';
import 'rent_text.dart';

Future<LeaseInfo?> pickLease(
  BuildContext context,
  LeaseSearchViewModel viewModel,
) => showAppSheet<LeaseInfo>(
  context,
  builder: (_) => _LeaseSearchSheet(viewModel: viewModel),
);

class const _LeaseSearchSheet({required final LeaseSearchViewModel viewModel})
    extends StatefulWidget {
  @override
  State<_LeaseSearchSheet> createState() => _LeaseSearchSheetState();
}

class _LeaseSearchSheetState() extends State<_LeaseSearchSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _last = '';

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_changed);
    _controller.addListener(() => _onQuery(_controller.text));
    unawaited(widget.viewModel.search(''));
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _onQuery(String query) {
    if (query == _last) return;
    _last = query;
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(widget.viewModel.search(query)),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.viewModel.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.viewModel.state;
    final leases = state.dataOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Choisir un bail',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Rechercher',
          placeholder: 'Ex. Hernandez, LOT-49335 ou BL-2026-71891',
          controller: _controller,
          textInputAction: TextInputAction.search,
          suffix: const Icon(Icons.search_rounded),
          maxLength: 100,
        ),
        const SizedBox(height: AppSpacing.md),
        if (state is Failed<List<LeaseInfo>> && leases == null)
          InlineMessage(message: state.message)
        else if (leases == null)
          const Skeleton(kind: SkeletonKind.compact, rows: 3)
        else if (leases.isEmpty)
          Text(
            'Aucun bail ne correspond à cette recherche.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.textMuted),
          )
        else ...[
          RuledGroup(
            children: [
              for (final lease in leases)
                CompactRow(
                  title: lease.tenantLabel,
                  subtitle: RentText.joined([lease.reference, lease.unitLabel]),
                  onTap: () => Navigator.of(context).pop(lease),
                ),
            ],
          ),
          if (widget.viewModel.truncated) ...[
            const SizedBox(height: AppSpacing.sm),
            const InlineMessage(
              message: 'D’autres baux correspondent : précisez la recherche pour les voir.',
              tone: PillTone.info,
            ),
          ],
        ],
      ],
    );
  }
}
