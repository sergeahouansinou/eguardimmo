import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/security/payment_redirect_policy.dart';
import '../../../../../../core/services/url_opener.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../core/widgets/ruled_facts.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../models/money_access.dart';
import '../../../money_route_names.dart';
import '../../widgets/banking_common.dart';
import '../models/payment_account.dart';
import '../viewmodels/online_viewmodels.dart';

/// Page d'ouverture du compte chez le prestataire : seul l'hôte d'inscription
/// de Stripe, en plus des hôtes de paiement déclarés, peut être ouvert.
bool onboardingAllowed(
  PaymentRedirectPolicy payments,
  String provider,
  Uri url,
) =>
    payments.allows(url) ||
    (provider == 'stripe' &&
        url.scheme == 'https' &&
        url.userInfo.isEmpty &&
        (!url.hasPort || url.port == 443) &&
        url.host.toLowerCase() == 'connect.stripe.com');

class const PaymentAccountScreen({super.key}) extends StatefulWidget {
  @override
  State<PaymentAccountScreen> createState() => _PaymentAccountScreenState();
}

class _PaymentAccountScreenState()
    extends State<PaymentAccountScreen>
    with WidgetsBindingObserver {
  bool _opened = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _opened) {
      _opened = false;
      context.read<PaymentAccountViewModel>().load();
    }
  }

  Future<void> _onboard(PaymentAccountViewModel viewModel) async {
    setState(() => _error = null);
    final result = await viewModel.onboard(reauthRunnerOf(context));
    if (!mounted) return;
    final announced = announce(
      context,
      result,
      'Demande envoyée.',
      onRefused: (message) => setState(() => _error = message),
    );
    final url = viewModel.pendingUrl;
    if (!announced || url == null) return;
    final provider = viewModel.state.dataOrNull?.account?.provider ?? 'stripe';
    if (!onboardingAllowed(
      context.read<PaymentRedirectPolicy>(),
      provider,
      url,
    )) {
      setState(
        () => _error =
            'Cette page d’ouverture de compte n’est pas reconnue : '
            'elle n’a pas été ouverte.',
      );
      return;
    }
    final opened = await context.read<UrlOpener>().open(url);
    if (!mounted) return;
    if (opened) {
      _opened = true;
    } else {
      setState(
        () =>
            _error = 'Impossible d’ouvrir la page du prestataire de paiement.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PaymentAccountViewModel>();
    final canWrite = canWriteDomain(context, MoneyDomain.pspAccount);
    return SubPageScaffold(
      title: 'Compte de paiement',
      fallbackRoute: MoneyRoutes.onlinePayments,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<PaymentAccountState>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, state) {
            final account = state.account;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    if (account == null)
                      const InlineMessage(
                        message:
                            'Aucun compte de paiement : ouvrez-en un pour '
                            'encaisser les loyers par carte ou prélèvement.',
                      )
                    else
                      _Facts(account: account),
                    if (account != null &&
                        account.status != PaymentAccountStatus.ready)
                      InlineMessage(
                        message:
                            account.status == PaymentAccountStatus.restricted
                            ? 'Le prestataire demande des informations '
                                  'complémentaires avant de réactiver les encaissements.'
                            : 'L’ouverture du compte n’est pas terminée.',
                        tone: PillTone.warning,
                      ),
                    if (_error case final message?)
                      InlineMessage(message: message),
                    if (canWrite && (account == null || !account.ready))
                      AppButton(
                        label: account == null
                            ? 'Ouvrir un compte de paiement'
                            : 'Poursuivre l’ouverture du compte',
                        expanded: true,
                        loading: viewModel.busy,
                        onPressed: () => _onboard(viewModel),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class const _Facts({required final PaymentAccount account})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RuledFacts(
    children: [
      KeyValueRow(
        label: 'État',
        value: switch (account.status) {
          PaymentAccountStatus.ready => 'Prêt à encaisser',
          PaymentAccountStatus.pending => 'Ouverture en cours',
          PaymentAccountStatus.restricted => 'Restreint',
        },
        tone: switch (account.status) {
          PaymentAccountStatus.ready => PillTone.success,
          PaymentAccountStatus.pending => PillTone.warning,
          PaymentAccountStatus.restricted => PillTone.danger,
        },
      ),
      if (account.onboardedAt case final at?)
        KeyValueRow(label: 'Ouvert le', value: dayText(at.toLocal())),
    ],
  );
}
