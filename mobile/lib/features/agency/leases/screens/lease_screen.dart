import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/lease_access.dart';
import '../models/lease_action_args.dart';
import '../models/lease_detail.dart';
import '../models/lease_follow_up.dart';
import '../viewmodels/lease_extras_viewmodel.dart';
import '../viewmodels/lease_follow_up_viewmodels.dart';
import '../viewmodels/lease_viewmodel.dart';
import '../widgets/detail/lease_detail_atoms.dart';
import '../widgets/detail/lease_detail_context.dart';
import '../widgets/detail/lease_dock.dart';
import '../widgets/detail/lease_edit_sheet.dart';
import '../widgets/detail/lease_file_openers.dart';
import '../widgets/detail/lease_hero.dart';
import '../widgets/detail/lease_management_section.dart';
import '../widgets/detail/lease_reject_sheet.dart';
import '../widgets/detail/lease_summary_cards.dart';
import '../widgets/detail/lease_tab_bar.dart';
import '../widgets/tabs/lease_activity_tab.dart';
import '../widgets/tabs/lease_contract_tab.dart';
import '../widgets/tabs/lease_documents_tab.dart';
import '../widgets/tabs/lease_finance_tab.dart';
import '../widgets/tabs/lease_tenant_tab.dart';

class const LeaseScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<LeaseScreen> createState() => _LeaseScreenState();
}

class _LeaseScreenState() extends State<LeaseScreen> {
  static const _unavailableWrite =
      'L’enregistrement n’a pas abouti. Réessayez dans un instant.';

  late int _tab = widget.initialTab;
  bool _teamLoaded = false;

  Future<void> _reload(bool team) => Future.wait([
    context.read<LeaseViewModel>().load(),
    context.read<LeaseExtrasViewModel>().load(),
    if (team) context.read<LeaseFollowUpViewModel>().load(),
  ]);

  Future<void> _open(
    String route, {
    Object? arguments,
    bool reload = false,
  }) async {
    final done = await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: arguments,
    );
    if (!mounted || !(reload || done == true)) return;
    final team = LeaseAccess.canWrite(
      context.read<AgencyAccessViewModel>().state.dataOrNull,
    );
    await _reload(team);
  }

  Future<void> _action(
    String leaseId,
    LeaseActionKind kind, {
    String? targetId,
    String? noticeRequestId,
  }) => _open(
    RouteName.agencyLeaseAction,
    arguments: LeaseActionArgs(
      kind: kind,
      leaseId: leaseId,
      targetId: targetId,
      noticeRequestId: noticeRequestId,
    ),
  );

  void _toast(String message, {bool warning = false}) {
    if (!mounted) return;
    showKitToast(context, message, warning: warning);
  }

  String? _refusal(WriteResult result) => switch (result) {
    WriteDone() => null,
    WriteRefused(:final message) => message,
    WriteIgnored() => _unavailableWrite,
  };

  Future<void> _edit(Lease lease) async {
    final viewModel = context.read<LeaseViewModel>();
    final saved = await showLeaseEditSheet(
      context,
      lease: lease,
      onSave: (note) async => _refusal(await viewModel.saveNote(note)),
    );
    if (saved == true) _toast('Modifications enregistrées');
  }

  Future<void> _tacit(bool value) async {
    final result = await context.read<LeaseViewModel>().setTacitRenewal(value);
    final refusal = _refusal(result);
    _toast(
      refusal ??
          (value
              ? 'Reconduction tacite activée'
              : 'Reconduction tacite désactivée'),
      warning: refusal != null,
    );
  }

  Future<void> _accept(InsuranceSubmission submission) async {
    final result = await context.read<LeaseFollowUpViewModel>().accept(
      submission.id,
    );
    final refusal = _refusal(result);
    _toast(refusal ?? 'Assurance acceptée', warning: refusal != null);
  }

  Future<void> _reject(InsuranceSubmission submission) async {
    final viewModel = context.read<LeaseFollowUpViewModel>();
    final done = await showLeaseRejectSheet(
      context,
      onReject: (reason) async =>
          _refusal(await viewModel.reject(submission.id, reason: reason)),
    );
    if (done == true) _toast('Justificatif refusé');
  }

  Future<void> _remind() async {
    final viewModel = context.read<LeaseFollowUpViewModel>();
    final confirmed = await showKitConfirm(
      context,
      title: 'Relancer les locataires ?',
      message:
          'Un rappel leur demande de déposer leur attestation d’assurance. '
          'Une seule relance est possible tous les 7 jours.',
      confirmLabel: 'Envoyer la relance',
    );
    if (!confirmed || !mounted) return;
    final refusal = _refusal(await viewModel.remind());
    _toast(refusal ?? 'Relance envoyée', warning: refusal != null);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseViewModel>();
    final extras = context.watch<LeaseExtrasViewModel>();
    final followUp = context.watch<LeaseFollowUpViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final team = LeaseAccess.canWrite(access);
    if (team && !_teamLoaded) {
      _teamLoaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(context.read<LeaseFollowUpViewModel>().load());
      });
    }
    final lease = viewModel.state.dataOrNull?.lease;
    final labels = [
      'Activités',
      'Contrat',
      'Locataire',
      'Finances',
      if (team) 'Documents',
    ];
    final tab = _tab < labels.length ? _tab : 0;
    return KitScreen(
      title: 'Contrat',
      actions: [
        if (team && lease != null && lease.canEditLight)
          KitIconButton(
            icon: LeaseIcons.pencil,
            tooltip: 'Modifier le garant et les notes',
            onPressed: () => _edit(lease),
          ),
      ],
      dock: lease == null || !team ? null : _dock(lease, tab),
      body: AsyncBody<LeaseView>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, view) {
          final detail = LeaseDetailContext(
            view: view,
            extras: extras.state.dataOrNull,
            today: context.read<AppClock>().now(),
            team: team,
            open: _open,
          );
          return KitList(
            onRefresh: () => _reload(team),
            children: [
              LeaseHero(lease: view.lease, tenancy: detail.tenancy),
              if (detail.tenancy?.mandate case final mandate?)
                LeaseMandateCard(
                  mandate: mandate,
                  mandantName: detail.tenancy?.mandantName,
                  onOpen: () => _open(
                    RouteName.agencyMandate,
                    arguments: ResourceArgs(mandate.id),
                  ),
                ),
              if (view.lease.signedOn case final signedOn?)
                LeaseSignedCard(
                  signedOn: signedOn,
                  onDownload: team && view.lease.signedFileId != null
                      ? () => openSignedLease(
                          context,
                          organization: viewModel.organization,
                          lease: view.lease,
                        )
                      : null,
                ),
              LeaseTabBar(
                labels: labels,
                selected: tab,
                onChanged: (index) => setState(() => _tab = index),
              ),
              ..._content(
                context,
                labels[tab],
                detail,
                viewModel.organization,
                followUp,
                team,
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    String label,
    LeaseDetailContext detail,
    String organization,
    LeaseFollowUpViewModel followUp,
    bool team,
  ) => switch (label) {
    'Contrat' => leaseContractTab(
      detail,
      onTacit: team && detail.lease.canEditAll ? _tacit : null,
    ),
    'Locataire' => leaseTenantTab(detail),
    'Finances' => leaseFinanceTab(detail),
    'Documents' => leaseDocumentsTab(
      context,
      detail,
      organization: organization,
      followUp: followUp.state,
      busy: followUp.busy,
      onRetryFollowUp: followUp.load,
      onAccept: _accept,
      onReject: _reject,
    ),
    _ => [
      ...leaseActivityTab(detail),
      ...leaseManagementSection(
        detail.lease,
        team: team,
        followUp: followUp.state,
        onAction: (kind, {targetId, noticeRequestId}) => _action(
          detail.lease.id,
          kind,
          targetId: targetId,
          noticeRequestId: noticeRequestId,
        ),
        onEdit: detail.lease.canEditAll
            ? () => _open(
                RouteName.agencyLeaseForm,
                arguments: ResourceArgs(detail.lease.id),
                reload: true,
              )
            : () => _edit(detail.lease),
        onRemind: _remind,
      ),
    ],
  };

  Widget? _dock(Lease lease, int tab) {
    if (lease.canSign) {
      return KitDock(
        primaryLabel: 'Signer le bail',
        onPrimary: () => _action(lease.id, LeaseActionKind.sign),
      );
    }
    if (!lease.canOperate || tab != 0) return null;
    final id = ResourceArgs(lease.id);
    return LeaseDock(
      items: [
        LeaseDockItem(
          label: 'Renouveler le bail',
          icon: LeaseIcons.renew,
          onPressed: lease.canRenew
              ? () => _open(
                  RouteName.agencyLeaseRenewal,
                  arguments: id,
                  reload: true,
                )
              : null,
        ),
        LeaseDockItem(
          label: 'Donner congé',
          icon: LeaseIcons.notice,
          onPressed: () => _open(
            RouteName.agencyLeaseTermination,
            arguments: ResourceArgs(lease.id, tab: 1),
            reload: true,
          ),
        ),
        LeaseDockItem(
          label: 'Résilier',
          icon: LeaseIcons.end,
          onPressed: () => _open(
            RouteName.agencyLeaseTermination,
            arguments: ResourceArgs(lease.id, tab: 0),
            reload: true,
          ),
        ),
      ],
    );
  }
}
