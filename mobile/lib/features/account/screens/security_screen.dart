import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/field_sheet.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/widgets/session_gate.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';
import '../viewmodels/security_viewmodel.dart';

class const SecurityScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SecurityViewModel>();
    return SubPageScaffold(
      title: 'Sécurité',
      fallbackRoute: RouteName.account,
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour gérer votre sécurité.',
        builder: (context, _) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: AsyncBody<SecuritySnapshot>(
            state: viewModel.state,
            onRetry: viewModel.load,
            builder: (context, snapshot) =>
                _SecurityBody(snapshot: snapshot, viewModel: viewModel),
          ),
        ),
      ),
    );
  }
}

class const _SecurityBody({
  required final SecuritySnapshot snapshot,
  required final SecurityViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final overview = snapshot.overview;
    final activity = snapshot.activity;
    final twoFactor = overview.twoFactor;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (activity.failedAttempts > 0) ...[
          InlineMessage(
            tone: PillTone.warning,
            message:
                '${activity.failedAttempts} tentative(s) de connexion échouée(s) ces 30 derniers jours.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const SectionLabel(title: 'Connexion'),
        RuledGroup(
          children: [
            NavTile(
              icon: Icons.password_rounded,
              title: overview.hasPassword
                  ? 'Mot de passe'
                  : 'Définir un mot de passe',
              subtitle: activity.passwordChangedAt == null
                  ? (overview.hasPassword ? 'Jamais modifié' : 'Non défini')
                  : 'Modifié le ${Formatters.dateLong(activity.passwordChangedAt!)}',
              onTap: () => _changePassword(context, overview.hasPassword),
            ),
            NavTile(
              icon: Icons.verified_user_outlined,
              title: 'Double authentification',
              subtitle: twoFactor.enabled
                  ? 'Activée · ${twoFactor.backupCodesRemaining}/${twoFactor.backupCodesTotal} codes de secours'
                  : twoFactor.pending
                  ? 'Activation à terminer'
                  : 'Désactivée',
              onTap: () async {
                await Navigator.pushNamed<Object?>(
                  context,
                  RouteName.accountTwoFactor,
                );
                viewModel.load().ignore();
              },
            ),
            NavTile(
              icon: Icons.devices_outlined,
              title: 'Appareils connectés',
              subtitle: activity.lastNewDeviceAt == null
                  ? 'Appareils autorisés à accéder à votre compte'
                  : 'Dernier nouvel appareil le ${Formatters.dateLong(activity.lastNewDeviceAt!)}',
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.accountDevices,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Comptes liés'),
        RuledColumn(
          children: [
            for (final account in overview.linkedAccounts)
              KeyValueRow(
                label: account.label,
                value: account.linked ? (account.email ?? 'Lié') : 'Non lié',
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _changePassword(BuildContext context, bool hasPassword) async {
    final service = context.read<AccountService>();
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showFieldSheet(
      context,
      title: hasPassword
          ? 'Changer le mot de passe'
          : 'Définir un mot de passe',
      intro: 'Vos autres appareils seront déconnectés.',
      fields: [
        if (hasPassword)
          const SheetField(
            key: 'current',
            serverKey: 'current_password',
            label: 'Mot de passe actuel',
            placeholder: 'Votre mot de passe actuel',
            obscure: true,
            autofillHints: [AutofillHints.password],
            validator: _required,
          ),
        const SheetField(
          key: 'password',
          label: 'Nouveau mot de passe',
          placeholder: '6 caractères minimum',
          obscure: true,
          autofillHints: [AutofillHints.newPassword],
          validator: _required,
        ),
        const SheetField(
          key: 'confirmation',
          label: 'Confirmation',
          placeholder: 'Saisissez-le à nouveau',
          obscure: true,
          autofillHints: [AutofillHints.newPassword],
          validator: _required,
        ),
      ],
      submit: (context, values) async {
        if (values['password'] != values['confirmation']) {
          return const GuardedRefused(
            'Les deux mots de passe ne correspondent pas.',
          );
        }
        return guardedWrite<bool>(context, () async {
          await service.changePassword(
            current: hasPassword ? values['current'] : null,
            password: values['password']!,
            confirmation: values['confirmation']!,
          );
          return true;
        }, reauth: true);
      },
    );
    if (!saved) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Mot de passe enregistré.')),
    );
    viewModel.load().ignore();
  }

  static String? _required(String? value) =>
      (value == null || value.isEmpty) ? 'Champ obligatoire.' : null;
}
