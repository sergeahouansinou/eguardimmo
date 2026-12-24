import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/state/idempotent_writes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/active_polling.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_dock.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/online_payment.dart';
import '../viewmodels/pay_rent_viewmodel.dart';
import '../widgets/pay_rent_steps.dart';

/// Écran 193 : « Payer mon loyer », en trois étapes. Le paiement passe par le
/// prestataire (mode du compte, test ou réel selon le serveur) ; aucune donnée
/// bancaire ne transite par l'application.
class const PayRentScreen({super.key}) extends StatefulWidget {
  @override
  State<PayRentScreen> createState() => _PayRentScreenState();
}

class _PayRentScreenState() extends State<PayRentScreen> {
  String? writeError;

  Future<bool> report(
    Future<WriteResult> Function() action,
    String success,
  ) async {
    setState(() => writeError = null);
    final result = await action();
    if (!mounted) return false;
    switch (result) {
      case WriteDone():
        showHomeToast(context, success);
        return true;
      case WriteRefused(:final message):
        setState(() => writeError = message);
      case WriteIgnored():
        break;
    }
    return false;
  }

  Future<void> _pay(PayRentViewModel viewModel) async {
    final done = await report(viewModel.pay, 'Paiement préparé.');
    if (done) await _resume(viewModel);
  }

  Future<void> _resume(PayRentViewModel viewModel) async {
    if (viewModel.sheetRequest != null) return viewModel.openSheet();
    if (viewModel.checkoutUrl case final url?) await _open(url);
  }

  Future<void> _open(Uri url) async {
    final opened = await context.read<UrlOpener>().open(url);
    if (!opened && mounted) {
      setState(
        () => writeError = 'La page de paiement n’a pas pu s’ouvrir. Réessayez dans un instant.',
      );
    }
  }

  SpDock? _dock(PayRentViewModel viewModel) {
    final options = viewModel.state.dataOrNull;
    if (options == null || (!options.available && viewModel.payment == null)) {
      return null;
    }
    return switch (viewModel.step) {
      PayStep.select => SpDock(
        primary: DockAction(
          label: 'Continuer',
          icon: SpIcons.chevron,
          onPressed: viewModel.review,
        ),
      ),
      PayStep.confirm => SpDock(
        primary: DockAction(
          label: viewModel.busy
              ? 'Préparation…'
              : 'Payer ${viewModel.selectedTotal?.text ?? ''}'.trim(),
          icon: SpIcons.secureCard,
          onPressed: viewModel.busy ? null : () => _pay(viewModel),
        ),
        secondary: [
          DockAction(
            label: 'Modifier ma sélection',
            onPressed: viewModel.busy ? null : viewModel.edit,
          ),
        ],
      ),
      PayStep.result => _resultDock(viewModel),
    };
  }

  SpDock _resultDock(PayRentViewModel viewModel) {
    final payment = viewModel.payment!;
    final status = payment.status;
    final locked = viewModel.busy || viewModel.presenting;
    if (status == OnlinePaymentStatus.succeeded) {
      return SpDock(
        primary: DockAction(
          label: 'Voir mes quittances',
          icon: SpIcons.receipt,
          onPressed: () =>
              RouterManager.go(Navigator.of(context), RouteName.tenantRent),
        ),
        secondary: [
          if (payment.installmentIds.firstOrNull case final id?)
            DockAction(
              label: 'Voir mes paiements',
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.tenantPayments,
                arguments: ResourceArgs(id),
              ),
            ),
        ],
      );
    }
    if (!status.isLive) {
      return SpDock(
        primary: DockAction(
          label: 'Nouveau paiement',
          onPressed: viewModel.restart,
        ),
      );
    }
    return SpDock(
      primary: viewModel.canResume
          ? DockAction(
              label: viewModel.presenting ? 'Ouverture…' : 'Reprendre',
              icon: SpIcons.secureCard,
              onPressed: locked ? null : () => _resume(viewModel),
            )
          : DockAction(
              label: 'Actualiser',
              onPressed: locked ? null : viewModel.refreshStatus,
            ),
      danger: status == OnlinePaymentStatus.pending && !viewModel.submitted
          ? DockAction(
              label: 'Annuler',
              onPressed: locked
                  ? null
                  : () => report(viewModel.cancel, 'Paiement annulé.'),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PayRentViewModel>();
    return ActivePolling(
      onActiveChanged: viewModel.setActive,
      child: SpaceDetail(
        title: 'Payer mon loyer',
        dock: _dock(viewModel),
        body: AsyncBody<PaymentOptions>(
          skeleton: SkeletonKind.detail,
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, options) => SpScroll(
            top: 0,
            bottom: 110,
            gap: 12,
            children: [
              if (options.available || viewModel.payment != null)
                PayStepBars(step: viewModel.step),
              ...switch (viewModel.step) {
                _ when !options.available && viewModel.payment == null => [
                  NoteLine(
                    icon: SpIcons.warning,
                    text: options.unavailableText,
                  ),
                  ..._inProgress(viewModel),
                ],
                PayStep.select => [
                  ..._inProgress(viewModel),
                  ..._select(viewModel, options),
                ],
                PayStep.confirm => _confirm(viewModel),
                PayStep.result => _result(viewModel),
              },
              if (writeError case final error?)
                Text(error, style: _error(context)),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _error(BuildContext context) =>
      const TextStyle(fontSize: 12, height: 16 / 12, color: HomeColors.error);

  List<Widget> _inProgress(PayRentViewModel viewModel) => [
    if (viewModel.inProgress.isNotEmpty) ...[
      const SectionHead(title: 'Paiement en cours'),
      RegGroup(
        children: [
          for (final payment in viewModel.inProgress)
            RegRow(
              onTap: () => viewModel.resume(payment),
              semanticLabel:
                  'Reprendre le paiement de ${payment.amount.text}, ${payment.status.label}',
              child: Row(
                spacing: 10,
                children: [
                  const SpIco(icon: SpIcons.pay, size: 32, radius: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(payment.method.label, style: SpText.strong),
                        Text(
                          'Commencé le ${Formatters.dateTime(payment.createdAt.toLocal())} · ${payment.status.label}',
                          style: SpText.tiny,
                        ),
                      ],
                    ),
                  ),
                  Text(payment.amount.text, style: SpText.strong),
                ],
              ),
            ),
        ],
      ),
    ],
  ];

  List<Widget> _select(PayRentViewModel viewModel, PaymentOptions options) {
    final now = DateUtils.dateOnly(DateTime.now());
    final count = viewModel.selected.length;
    return [
      SectionHead(
        title: 'Échéances à régler',
        trailing: Text(
          '$count sélectionnée${count > 1 ? 's' : ''}',
          style: SpText.tiny,
        ),
      ),
      RegGroup(
        children: [
          for (final installment in viewModel.payable)
            PayInstallmentRow(
              installment: installment,
              selected: viewModel.selected.contains(installment.id),
              late: installment.dueDate.isBefore(now),
              onToggle: () => viewModel.toggle(installment.id),
            ),
        ],
      ),
      const SectionHead(title: 'Moyen de paiement'),
      RegGroup(
        children: [
          for (final method in options.methods)
            PayMethodRow(
              method: method,
              selected: viewModel.method == method,
              onPick: () => viewModel.choose(method),
            ),
        ],
      ),
      const NoteLine(
        text: 'Paiement sécurisé : vous réglez sur la page de notre prestataire. Aucune donnée bancaire n’est saisie ni conservée dans l’application.',
      ),
      KpiGrid(
        big: true,
        items: [
          KpiItem(
            label: 'Montant dû',
            value: viewModel.selectedTotal?.text ?? '—',
            color: HomeColors.accentDark,
          ),
        ],
      ),
      if (viewModel.selectionError case final error?)
        Semantics(liveRegion: true, child: Text(error, style: _error(context))),
    ];
  }

  List<Widget> _confirm(PayRentViewModel viewModel) => [
    const SectionHead(title: 'Confirmer le paiement'),
    PayRecap(
      count: viewModel.selected.length,
      method: viewModel.method!.label,
      total: viewModel.selectedTotal,
    ),
    const NoteLine(
      icon: SpIcons.info,
      text: 'Vous serez redirigé vers la page sécurisée du prestataire. Une quittance vous est envoyée une fois le loyer soldé.',
    ),
  ];

  List<Widget> _result(PayRentViewModel viewModel) {
    final payment = viewModel.payment!;
    final status = payment.status;
    return [
      const SizedBox(height: 8),
      PayOutcome(status: status),
      PayTicket(
        payment: payment,
        status: StatusPart(status.label, switch (status) {
          OnlinePaymentStatus.succeeded => StatusTone.ok,
          OnlinePaymentStatus.pending ||
          OnlinePaymentStatus.processing => StatusTone.info,
          _ => StatusTone.error,
        }),
      ),
      if (status.isLive && viewModel.canResume)
        SpTextButton(label: 'Actualiser', onPressed: viewModel.refreshStatus),
      if (status == OnlinePaymentStatus.succeeded)
        const NoteLine(
          icon: SpIcons.hint,
          text: 'Votre quittance est émise dès que l’échéance est soldée ; elle apparaît dans Mes quittances.',
        ),
      for (final error in [
        if (status.isLive) viewModel.checkoutError,
        viewModel.sheetError,
        viewModel.statusError,
      ])
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(error, style: _error(context)),
          ),
    ];
  }
}
