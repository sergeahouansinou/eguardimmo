import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../models/portfolio.dart';
import '../../../services/agency_service.dart';
import '../viewmodels/lease_picker_viewmodel.dart';

/// Choix d'un bail pour consulter sa situation comptable.
Future<AgencyLease?> showLeasePicker(
  BuildContext context, {
  required AgencyService service,
  required String organization,
}) => showAppSheet<AgencyLease>(
  context,
  builder: (_) => LeasePicker(service: service, organization: organization),
);

class const LeasePicker({
  super.key,
  required final AgencyService service,
  required final String organization,
}) extends StatefulWidget {
  @override
  State<LeasePicker> createState() => _LeasePickerState();
}

class _LeasePickerState() extends State<LeasePicker> {
  final _search = TextEditingController();
  late final LeasePickerViewModel _viewModel = LeasePickerViewModel(
    widget.service,
    widget.organization,
  )..load();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  List<AgencyLease> _shown(List<AgencyLease> leases) {
    final terms = ListDisplaySpec.fold(
      _search.text.trim(),
    ).split(RegExp(r'\s+'))..removeWhere((term) => term.isEmpty);
    return [
      for (final lease in leases)
        if (terms.every(
          ListDisplaySpec.fold(
            '${lease.reference} ${lease.unitLabel ?? ''} ${lease.tenantNames.join(' ')}',
          ).contains,
        ))
          lease,
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => _content(context, _viewModel),
  );

  Widget _content(BuildContext context, LeasePickerViewModel viewModel) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Bail', style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Rechercher',
          placeholder: 'Locataire, bien ou référence du bail',
          controller: _search,
          textInputAction: TextInputAction.search,
          suffix: const Icon(Icons.search_rounded),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 360,
          child: AsyncBody<List<AgencyLease>>(
            state: viewModel.state,
            onRetry: viewModel.load,
            skeleton: SkeletonKind.compact,
            isEmpty: (leases) => _shown(leases).isEmpty,
            emptyMessage: 'Aucun bail ne correspond.',
            builder: (context, leases) => ListView(
              children: [
                RuledGroup(
                  children: [
                    for (final lease in _shown(leases))
                      RegisterRow(
                        title: lease.tenantNames.isEmpty
                            ? lease.reference
                            : lease.tenantNames.join(', '),
                        subtitle: [
                          lease.reference,
                          ?lease.unitLabel,
                          'depuis le ${Formatters.dateLong(lease.startsOn)}',
                        ].join(' · '),
                        onTap: () => Navigator.of(context).pop(lease),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
