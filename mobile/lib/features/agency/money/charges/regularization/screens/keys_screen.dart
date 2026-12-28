import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/write_reporting.dart';
import '../../../money_route_names.dart';
import '../../charges_route_names.dart';
import '../../common/models/charges_choices.dart';
import '../../common/viewmodels/charges_choices_viewmodel.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/charge_key.dart';
import '../viewmodels/keys_viewmodel.dart';
import '../widgets/key_form_sheet.dart';
import '../widgets/key_sheet.dart';

class const KeysScreen({super.key}) extends StatefulWidget {
  @override
  State<KeysScreen> createState() => _KeysScreenState();
}

class _KeysScreenState()
    extends State<KeysScreen>
    with WriteReporting<KeysScreen> {
  Future<void> _create(KeysViewModel viewModel) async {
    final form = await askKeyForm(context, units: viewModel.units);
    if (form == null || !mounted) return;
    await report(
      () => viewModel.create(
        label: form.label,
        kind: form.kind,
        validFrom: form.validFrom,
        shares: form.shares,
      ),
      'Clé créée.',
    );
  }

  Future<void> _open(KeysViewModel viewModel, ChargeKey chargeKey) async {
    final canWrite = context.chargesPermissions.write;
    final action = await showKeySheet(
      context,
      chargeKey: chargeKey,
      units: viewModel.units,
      canWrite: canWrite,
    );
    if (action == null || !mounted) return;
    switch (action) {
      case KeyAction.newVersion:
        final form = await askKeyForm(
          context,
          units: viewModel.units,
          existing: chargeKey,
        );
        if (form != null && mounted) {
          await report(
            () => viewModel.addVersion(
              chargeKey,
              validFrom: form.validFrom,
              shares: form.shares,
            ),
            'Version enregistrée.',
          );
        }
      case KeyAction.archive:
        final confirmed = await confirmAction(
          context,
          title: 'Archiver cette clé ?',
          message: 'Une clé archivée ne peut plus servir à de nouveaux postes ; les exercices déjà calculés ne changent pas.',
          confirmLabel: 'Archiver la clé',
        );
        if (confirmed && mounted) {
          await report(() => viewModel.archive(chargeKey), 'Clé archivée.');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<KeysViewModel>();
    final choices = context.chargesChoices;
    final permissions = context.chargesPermissions;
    return SubPageScaffold(
      title: 'Clés de répartition',
      fallbackRoute: MoneyRoutes.exercises,
      action: permissions.write && viewModel.state.dataOrNull != null
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouvelle clé',
              onPressed: viewModel.busy ? null : () => _create(viewModel),
            )
          : null,
      body: AsyncBody<List<ChargeKey>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (keys) => keys.isEmpty,
        emptyMessage: 'Ce bien n’a pas encore de clé de répartition.',
        builder: (context, keys) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (writeError case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(
                choices?.propertyName(viewModel.propertyId) ?? 'Bien',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              RuledGroup(
                children: [
                  for (final key in keys)
                    RegisterRow(
                      title: key.label,
                      subtitle: [
                        key.kind.label,
                        if (key.current case final version?)
                          'depuis le ${Formatters.dateLong(version.validFrom)}',
                      ].join(' · '),
                      status: key.archived
                          ? const StatusPill(label: 'Archivée')
                          : null,
                      onTap: () => _open(viewModel, key),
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

class const PropertyChooserScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final choices = context.watch<ChargesChoicesViewModel>();
    return SubPageScaffold(
      title: 'Clés de répartition',
      fallbackRoute: MoneyRoutes.exercises,
      body: AsyncBody<ChargesChoices>(
        state: choices.state,
        onRetry: choices.load,
        isEmpty: (data) => data.properties.isEmpty,
        emptyMessage: 'Aucun bien à répartir pour le moment.',
        builder: (context, data) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            Text(
              'Choisissez le bien dont vous voulez voir les clés.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            RuledGroup(
              children: [
                for (final property in data.properties)
                  RegisterRow(
                    title: property.name,
                    onTap: () =>
                        Navigator.pushReplacementNamed<Object?, Object?>(
                          context,
                          ChargesRoutes.keys,
                          arguments: ResourceArgs(property.id),
                        ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
