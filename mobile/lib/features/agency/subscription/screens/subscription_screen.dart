import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/url_opener.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/billing_catalog.dart';
import '../models/billing_subscription.dart';
import '../models/subscription_overview.dart';
import '../viewmodels/subscription_viewmodel.dart';
import '../widgets/invoices_section.dart';
import '../widgets/plan_sheet.dart';
import '../widgets/plans_section.dart';
import '../widgets/subscription_actions.dart';
import '../widgets/subscription_notices.dart';
import '../widgets/subscription_summary.dart';
import '../widgets/usage_section.dart';

class const SubscriptionScreen({super.key}) extends StatefulWidget {
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState()
    extends State<SubscriptionScreen>
    with WidgetsBindingObserver {
  static const _twoFactorRequired = 'two_factor_required';

  String? _failure;
  bool _needsTwoFactor = false;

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
    if (state == AppLifecycleState.resumed) {
      context.read<SubscriptionViewModel>().refreshAfterReturn().ignore();
    }
  }

  void _announce(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _run<T extends Object>(
    Future<T> Function() action, {
    required Future<void> Function(T value) onDone,
  }) async {
    setState(() {
      _failure = null;
      _needsTwoFactor = false;
    });
    final outcome = await guardedWrite<T>(context, action, reauth: true);
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone<T>(:final value?):
        await onDone(value);
      case GuardedRefused(:final code, :final message):
        setState(() {
          _needsTwoFactor = code == _twoFactorRequired;
          _failure = _needsTwoFactor
              ? 'Activez la double authentification pour gérer l’abonnement.'
              : message;
        });
      default:
        break;
    }
  }

  Future<bool> _open(Uri url) async {
    final opened = await context.read<UrlOpener>().open(url);
    if (!opened && mounted) {
      setState(
        () => _failure =
            'Le lien n’a pas pu s’ouvrir. Réessayez dans un instant.',
      );
    }
    return opened;
  }

  Future<void> _choose(
    SubscriptionViewModel viewModel,
    SubscriptionOverview overview,
    BillingPlan plan,
  ) async {
    final subscription = overview.subscription!;
    final choice = await showPlanSheet(
      context,
      plan: plan,
      subscription: subscription,
      canChange: overview.canManage && _canChange(overview),
    );
    if (choice == null || !mounted) return;
    if (subscription.firstPurchase) {
      await _run<Uri>(
        () => viewModel.startHostedCheckout(plan.code, choice.interval),
        onDone: (url) async {
          if (await _open(url)) {
            viewModel.markAwaitingPayment();
          }
        },
      );
      return;
    }
    await _run<bool>(() async {
      await viewModel.change(plan.code, choice.interval);
      return true;
    }, onDone: (_) async => _announce('Formule modifiée.'));
  }

  bool _canChange(SubscriptionOverview overview) {
    final subscription = overview.subscription!;
    return (overview.catalog?.onlinePayment ?? false) &&
        (subscription.firstPurchase || subscription.canChangePlan);
  }

  Future<void> _portal(SubscriptionViewModel viewModel) =>
      _run<Uri>(viewModel.openPortal, onDone: _open);

  Future<void> _cancel(
    SubscriptionViewModel viewModel,
    BillingSubscription subscription,
  ) async {
    final end = subscription.periodEnd;
    final confirmed = await confirmAction(
      context,
      title: 'Résilier l’abonnement ?',
      message: end == null
          ? 'Le renouvellement s’arrête. Vous repassez à la formule gratuite à la fin de la période, sans perte de données.'
          : 'Votre formule reste active jusqu’au ${Formatters.dateLong(end.toLocal())}, puis l’agence repasse à la formule gratuite, sans perte de données.',
      confirmLabel: 'Résilier',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !mounted) return;
    await _run<bool>(() async {
      await viewModel.cancel();
      return true;
    }, onDone: (_) async => _announce('Résiliation programmée.'));
  }

  Future<void> _resume(SubscriptionViewModel viewModel) => _run<bool>(() async {
    await viewModel.resume();
    return true;
  }, onDone: (_) async => _announce('Abonnement repris.'));

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SubscriptionViewModel>();
    return SubPageScaffold(
      title: 'Abonnement',
      fallbackRoute: RouteName.agencyMenu,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            flex: 0,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.md,
                AppSpacing.screenGutter,
                0,
              ),
              child: SubscriptionNotices(
                failure: _failure,
                needsTwoFactor: _needsTwoFactor,
                awaitingPayment:
                    viewModel.awaitingPayment &&
                    !(viewModel.state.dataOrNull?.subscription?.paid ?? false),
                refreshing: viewModel.state.isLoading,
                onEnableTwoFactor: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.accountTwoFactor,
                ),
                onRefresh: viewModel.load,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: viewModel.load,
              child: AsyncBody<SubscriptionOverview>(
                skeleton: SkeletonKind.list,
                state: viewModel.state,
                onRetry: viewModel.load,
                builder: (context, overview) => overview.subscription == null
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(
                            height: 320,
                            child: StateMessage(
                              icon: Icons.receipt_long_rounded,
                              title: 'Abonnement',
                              message:
                                  'Aucun abonnement associé à cette agence.',
                            ),
                          ),
                        ],
                      )
                    : _content(viewModel, overview),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(
    SubscriptionViewModel viewModel,
    SubscriptionOverview overview,
  ) {
    final subscription = overview.subscription!;
    final catalog = overview.catalog;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        const SectionLabel(title: 'Formule actuelle'),
        SubscriptionSummary(subscription: subscription),
        if (overview.canManage)
          SubscriptionActions(
            subscription: subscription,
            busy: viewModel.busy,
            onPortal: () => _portal(viewModel),
            onCancel: () => _cancel(viewModel, subscription),
            onResume: () => _resume(viewModel),
          ),
        const SizedBox(height: AppSpacing.section),
        UsageSection(usage: overview.usage),
        if (catalog != null)
          PlansSection(
            catalog: catalog,
            subscription: subscription,
            onOpen: (plan) => _choose(viewModel, overview, plan),
          ),
        if (overview.canManage) InvoicesSection(onOpen: _open),
      ],
    );
  }
}
