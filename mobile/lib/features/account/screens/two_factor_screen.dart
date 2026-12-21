import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/field_sheet.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/widgets/session_gate.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';
import '../viewmodels/security_viewmodel.dart';
import '../widgets/recovery_codes_card.dart';

class const TwoFactorScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SecurityViewModel>();
    return SubPageScaffold(
      title: 'Double authentification',
      fallbackRoute: RouteName.accountSecurity,
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour gérer votre sécurité.',
        builder: (context, _) => AsyncBody<SecuritySnapshot>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, snapshot) => _TwoFactorBody(
            status: snapshot.overview.twoFactor,
            reload: viewModel.load,
          ),
        ),
      ),
    );
  }
}

class const _TwoFactorBody({
  required final TwoFactorStatus status,
  required final Future<void> Function() reload,
}) extends StatefulWidget {
  @override
  State<_TwoFactorBody> createState() => _TwoFactorBodyState();
}

class _TwoFactorBodyState() extends State<_TwoFactorBody> {
  TwoFactorSetup? _setup;
  List<String>? _codes;
  String? _failure;
  bool _busy = false;

  AccountService get _service => context.read<AccountService>();

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _failure = null;
    });
    final outcome = await guardedWrite<TwoFactorSetup>(
      context,
      _service.startTwoFactor,
      reauth: true,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (outcome) {
        case GuardedDone<TwoFactorSetup>(:final value?):
          _setup = value;
        case GuardedRefused(:final message):
          _failure = message;
        default:
          break;
      }
    });
  }

  Future<void> _confirm() async {
    List<String>? codes;
    final confirmed = await showFieldSheet(
      context,
      title: 'Confirmer l’activation',
      intro: 'Saisissez le code à 6 chiffres affiché par votre application.',
      submitLabel: 'Activer',
      fields: [
        SheetField(
          key: 'code',
          label: 'Code à 6 chiffres',
          placeholder: '123456',
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofillHints: const [AutofillHints.oneTimeCode],
          validator: (value) => RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
              ? null
              : 'Saisissez les 6 chiffres du code.',
        ),
      ],
      submit: (context, values) async {
        final outcome = await guardedWrite<List<String>>(
          context,
          () => _service.confirmTwoFactor(values['code']!.trim()),
        );
        if (outcome case GuardedDone<List<String>>(:final value?)) {
          codes = value;
        }
        return outcome;
      },
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _setup = null;
      _codes = codes;
    });
    await widget.reload();
  }

  Future<void> _regenerate() async {
    final confirmed = await confirmAction(
      context,
      title: 'Régénérer les codes de secours ?',
      message: 'Les anciens codes cessent de fonctionner.',
      confirmLabel: 'Régénérer',
      keepLabel: 'Annuler',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final outcome = await guardedWrite<List<String>>(
      context,
      _service.regenerateRecoveryCodes,
      reauth: true,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (outcome) {
        case GuardedDone<List<String>>(:final value?):
          _codes = value;
        case GuardedRefused(:final message):
          _failure = message;
        default:
          break;
      }
    });
    await widget.reload();
  }

  Future<void> _disable() async {
    final confirmed = await confirmAction(
      context,
      title: 'Désactiver la double authentification ?',
      message: 'Votre compte ne sera plus protégé que par votre mot de passe. Vos autres appareils seront déconnectés.',
      confirmLabel: 'Désactiver',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final outcome = await guardedWrite<bool>(context, () async {
      await _service.disableTwoFactor();
      return true;
    }, reauth: true);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (outcome case GuardedRefused(:final message)) _failure = message;
      if (outcome is GuardedDone) _codes = null;
    });
    await widget.reload();
  }

  Future<void> _openAuthenticator(TwoFactorSetup setup) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await context.read<UrlOpener>().openAuthenticator(
      Uri.parse(setup.otpauthUri),
    );
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Aucune application d’authentification trouvée. Copiez la clé et saisissez-la dans votre application.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final setup = _setup;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (_failure case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        if (_codes case final codes?) ...[
          RecoveryCodesCard(
            codes: codes,
            onDone: () => setState(() => _codes = null),
          ),
          const SizedBox(height: AppSpacing.section),
        ],
        if (status.enabled) ..._enabled(context, status) else ..._off(setup),
      ],
    );
  }

  List<Widget> _enabled(BuildContext context, TwoFactorStatus status) => [
    const StatusPill(label: 'Activée', tone: PillTone.success),
    const SizedBox(height: AppSpacing.sm),
    Text(
      [
        if (status.enabledAt case final at?)
          'Activée le ${Formatters.dateLong(at)}.',
        '${status.backupCodesRemaining} code(s) de secours restant(s) sur ${status.backupCodesTotal}.',
      ].join(' '),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    const SizedBox(height: AppSpacing.lg),
    AppButton(
      label: 'Régénérer les codes de secours',
      style: AppButtonStyle.outline,
      expanded: true,
      loading: _busy,
      onPressed: _regenerate,
    ),
    const SizedBox(height: AppSpacing.md),
    AppButton(
      label: 'Désactiver',
      style: AppButtonStyle.dangerOutline,
      expanded: true,
      loading: _busy,
      onPressed: _disable,
    ),
  ];

  List<Widget> _off(TwoFactorSetup? setup) => [
    if (setup == null) ...[
      Text(
        'Ajoutez un second contrôle à la connexion : un code à 6 chiffres généré par une application d’authentification.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      if (widget.status.pending) ...[
        const SizedBox(height: AppSpacing.md),
        const InlineMessage(
          tone: PillTone.warning,
          message: 'Une activation a été commencée sans être confirmée. Reprenez-la pour obtenir une nouvelle clé.',
        ),
      ],
      const SizedBox(height: AppSpacing.lg),
      AppButton(
        label: widget.status.pending ? 'Reprendre l’activation' : 'Activer',
        expanded: true,
        loading: _busy,
        onPressed: _start,
      ),
    ] else ...[
      const SectionLabel(title: 'Étape 1 : ajouter la clé'),
      _SecretCard(setup: setup),
      const SizedBox(height: AppSpacing.md),
      AppButton(
        label: 'Ouvrir mon application d’authentification',
        style: AppButtonStyle.outline,
        expanded: true,
        onPressed: () => _openAuthenticator(setup),
      ),
      const SizedBox(height: AppSpacing.section),
      const SectionLabel(title: 'Étape 2 : confirmer'),
      AppButton(label: 'Saisir le code', expanded: true, onPressed: _confirm),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'La clé expire le ${Formatters.dateTime(setup.expiresAt.toLocal())}.',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.palette.textMuted),
      ),
    ],
  ];
}

class const _SecretCard({required final TwoFactorSetup setup})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RuledGroup(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Text('Clé de configuration', style: theme.textTheme.labelLarge),
              SelectableText(
                setup.groupedSecret,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  letterSpacing: 1,
                ),
              ),
              AppButton(
                label: 'Copier la clé',
                style: AppButtonStyle.ghost,
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: setup.secret));
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Clé copiée.')),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
