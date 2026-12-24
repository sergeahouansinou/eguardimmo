import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/security/payment_redirect_policy.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/url_opener.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_dock.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/billing_catalog.dart';
import '../models/billing_subscription.dart';
import '../models/subscription_overview.dart';
import '../models/usage_comparison.dart';
import '../viewmodels/identity_viewmodel.dart';
import '../viewmodels/invoices_viewmodel.dart';
import '../viewmodels/subscription_viewmodel.dart';
import '../widgets/billing_card.dart';
import '../widgets/invoices_card.dart';
import '../widgets/plan_picker.dart';
import '../widgets/subscription_notices.dart';
import '../widgets/subscription_sheets.dart';
import '../widgets/subscription_status_card.dart';
import '../widgets/usage_card.dart';

class const SubscriptionScreen({super.key}) extends StatefulWidget {
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState()
    extends State<SubscriptionScreen>
    with WidgetsBindingObserver {
  static const _twoFactorRequired = 'two_factor_required';
  static const _untrustedLink = 'Cette adresse de paiement n’est pas reconnue.';

  String? _failure;
  bool _needsTwoFactor = false;
  String? _selected;
  String? _compared;
  BillingInterval _interval = BillingInterval.month;
  bool _identityRequested = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<SubscriptionViewModel>().refreshAfterReturn().ignore();
    }
  }

  void _showTop() {
    if (!_scroll.hasClients || _scroll.offset == 0) return;
    _scroll
        .animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        )
        .ignore();
  }

  void _fail(String message) {
    setState(() => _failure = message);
    _showTop();
  }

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
        _showTop();
      default:
        break;
    }
  }

  Future<bool> _openOpener(Uri url) async {
    final opened = await context.read<UrlOpener>().open(url);
    if (!opened && mounted) {
      _fail('Le lien n’a pas pu s’ouvrir. Réessayez dans un instant.');
    }
    return opened;
  }

  Future<bool> _openPayment(Uri url) async {
    if (!context.read<PaymentRedirectPolicy>().allows(url)) {
      _fail(_untrustedLink);
      return false;
    }
    return _openOpener(url);
  }

  Future<void> _openInvoice(Uri url) async {
    final host = url.host.toLowerCase();
    if (url.scheme != 'https' ||
        !(host == 'stripe.com' || host.endsWith('.stripe.com'))) {
      _fail(_untrustedLink);
      return;
    }
    await _openOpener(url);
  }

  Future<void> _choose(
    SubscriptionViewModel viewModel,
    SubscriptionOverview overview,
    BillingPlan plan,
  ) async {
    final subscription = overview.subscription!;
    final confirmed = await showPlanConfirm(
      context,
      plan: plan,
      interval: _interval,
      price: plan.priceFor(_interval),
      firstPurchase: subscription.firstPurchase,
      periodEnd: subscription.periodEnd,
    );
    if (!confirmed || !mounted) return;
    if (subscription.firstPurchase) {
      await _run<Uri>(
        () => viewModel.startHostedCheckout(plan.code, _interval),
        onDone: (url) async {
          if (await _openPayment(url)) {
            viewModel.markAwaitingPayment();
            _showTop();
          }
        },
      );
      return;
    }
    await _run<bool>(() async {
      await viewModel.change(plan.code, _interval);
      return true;
    }, onDone: (_) async => agToast(context, 'Formule ${plan.name} activée'));
  }

  Future<void> _payment(
    SubscriptionViewModel viewModel,
    BillingSubscription subscription,
  ) async {
    if (!subscription.hasBillingAccount) {
      _fail(
        'Le moyen de paiement s’enregistre lors du paiement de la première '
        'formule : choisissez une formule ci-dessus.',
      );
      return;
    }
    final choice = await showPaymentMethodSheet(context, replacing: true);
    if (choice == null || !mounted) return;
    await _run<Uri>(viewModel.openPortal, onDone: _openPayment);
  }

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
    }, onDone: (_) async => agToast(context, 'Résiliation programmée.'));
  }

  Future<void> _resume(SubscriptionViewModel viewModel) => _run<bool>(() async {
    await viewModel.resume();
    return true;
  }, onDone: (_) async => agToast(context, 'Abonnement repris.'));

  BillingPlan? _selectedPlan(SubscriptionOverview overview) {
    final plans = overview.catalog?.plans ?? const <BillingPlan>[];
    for (final plan in plans) {
      if (plan.code == _selected) return plan;
    }
    for (final plan in plans) {
      if (plan.code != overview.subscription!.planCode) return plan;
    }
    return plans.isEmpty ? null : plans.first;
  }

  bool _isCurrent(BillingSubscription subscription, BillingPlan plan) =>
      subscription.paid &&
      plan.code == subscription.planCode &&
      subscription.interval == _interval;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SubscriptionViewModel>();
    final overview = viewModel.state.dataOrNull;
    final subscription = overview?.subscription;
    final plan = overview == null ? null : _selectedPlan(overview);
    return AgPage(
      title: 'Abonnement',
      controller: _scroll,
      onBack: () => _back(context),
      dock: overview != null && subscription != null && overview.canManage
          ? _dock(viewModel, overview, subscription, plan)
          : null,
      children: _children(viewModel, overview, plan),
    );
  }

  void _back(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(RouteName.agencyMenu);
    }
  }

  Widget? _dock(
    SubscriptionViewModel viewModel,
    SubscriptionOverview overview,
    BillingSubscription subscription,
    BillingPlan? plan,
  ) {
    if (plan == null) return null;
    final online = overview.catalog?.onlinePayment ?? false;
    final same = _isCurrent(subscription, plan);
    final priced = plan.priceFor(_interval) != null;
    final label = !online
        ? 'Paiement en ligne indisponible'
        : same
        ? 'Formule ${plan.name} choisie'
        : 'Choisir ${plan.name}';
    final allowed =
        online &&
        priced &&
        !same &&
        (subscription.firstPurchase || subscription.canChangePlan);
    return AgDock(
      primary: AgButton(
        label: label,
        busy: viewModel.busy,
        onPressed: allowed ? () => _choose(viewModel, overview, plan) : null,
      ),
    );
  }

  List<Widget> _children(
    SubscriptionViewModel viewModel,
    SubscriptionOverview? overview,
    BillingPlan? plan,
  ) {
    if (overview == null) {
      return [
        SizedBox(
          height: 420,
          child: switch (viewModel.state) {
            Failed<SubscriptionOverview>(:final message) => StateMessage(
              message: message,
              actionLabel: 'Réessayer',
              onAction: viewModel.load,
            ),
            _ => const Skeleton(kind: SkeletonKind.list),
          },
        ),
      ];
    }
    final subscription = overview.subscription;
    if (subscription == null) {
      return const [
        SizedBox(
          height: 320,
          child: StateMessage(
            icon: Icons.receipt_long_rounded,
            title: 'Abonnement',
            message: 'Aucun abonnement associé à cette agence.',
          ),
        ),
      ];
    }
    final catalog = overview.catalog;
    final options = UsageComparison.options(
      subscription: subscription,
      usage: overview.usage,
      catalog: catalog,
    );
    final compared = options.firstWhere(
      (option) => option.code == _compared,
      orElse: () => options.firstWhere(
        (option) => option.code == subscription.planCode,
        orElse: () => options.first,
      ),
    );
    final now = context.read<AppClock>().now();
    final identity = context.watch<IdentityViewModel>();
    final invoices = context.watch<InvoicesViewModel>();
    if (!_identityRequested && overview.canManage) {
      _identityRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<InvoicesViewModel>().load().ignore();
      });
    }
    final trialEnd = subscription.trialEndsAt;
    return [
      SubscriptionNotices(
        failure: _failure,
        needsTwoFactor: _needsTwoFactor,
        awaitingPayment:
            viewModel.awaitingPayment &&
            !(viewModel.state.dataOrNull?.subscription?.paid ?? false),
        refreshing: viewModel.state.isLoading,
        onEnableTwoFactor: () =>
            Navigator.pushNamed<Object?>(context, RouteName.accountTwoFactor),
        onRefresh: viewModel.load,
      ),
      SubscriptionStatusCard(subscription: subscription, now: now),
      if (overview.usage.isNotEmpty) ...[
        const AgSection(title: 'Utilisation et limites'),
        UsageCard(
          options: options,
          compared: compared,
          rows: UsageComparison.rows(overview.usage, compared),
          onCompare: (code) => setState(() => _compared = code),
        ),
      ],
      if (catalog != null) ...[
        const AgSection(title: 'Changer de formule'),
        PlanPicker(
          catalog: catalog,
          subscription: subscription,
          selected: plan?.code,
          interval: _interval,
          onSelect: (code) => setState(() => _selected = code),
          onInterval: (value) => setState(() => _interval = value),
        ),
        Text(
          !catalog.onlinePayment
              ? 'Le paiement en ligne n’est pas disponible pour cette agence : '
                    'les formules sont affichées à titre indicatif.'
              : !overview.canManage
              ? 'Seuls le titulaire et les administrateurs peuvent changer de '
                    'formule.'
              : subscription.firstPurchase
              ? 'Prix hors taxes. La formule s’active à la confirmation du '
                    'paiement.'
              : 'Prix hors taxes. Le changement prend effet immédiatement.',
          textAlign: TextAlign.center,
          style: AgText.tiny,
        ),
      ],
      const AgSection(title: 'Paiement et facturation'),
      BillingCard(
        subscription: subscription,
        identity: identity.state,
        canManage: overview.canManage,
        busy: viewModel.busy,
        onPayment: () => _payment(viewModel, subscription),
        onRetryIdentity: identity.load,
        onEditIdentity: () => Navigator.pushNamed<Object?>(
          context,
          RouteName.agencySettingsGeneral,
        ),
        onCancel: () => _cancel(viewModel, subscription),
        onResume: () => _resume(viewModel),
      ),
      if (overview.canManage)
        InvoicesCard(
          state: invoices.state,
          emptyText:
              trialEnd != null &&
                  subscription.status == SubscriptionStatus.trialing
              ? 'Aucune facture pendant l’essai. La première sera émise le '
                    '${Formatters.dateLong(trialEnd.toLocal())}.'
              : 'Aucune facture pour le moment.',
          onOpen: _openInvoice,
          onRetry: invoices.load,
        ),
    ];
  }
}
