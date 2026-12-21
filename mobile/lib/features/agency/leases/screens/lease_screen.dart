import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../models/agency_access.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/lease_access.dart';
import '../models/lease_action_args.dart';
import '../models/lease_detail.dart';
import '../viewmodels/lease_follow_up_viewmodels.dart';
import '../viewmodels/lease_viewmodel.dart';
import '../widgets/lease_actions_menu.dart';
import '../widgets/lease_header.dart';
import '../widgets/tabs/lease_documents_tab.dart';
import '../widgets/tabs/lease_follow_up_tab.dart';
import '../widgets/tabs/lease_parties_tab.dart';
import '../widgets/tabs/lease_rent_tab.dart';
import '../widgets/tabs/lease_summary_tab.dart';
import '../widgets/tabs/lease_units_tab.dart';

class const LeaseScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<LeaseScreen> createState() => _LeaseScreenState();
}

class _LeaseScreenState() extends State<LeaseScreen> {
  late int _tab = widget.initialTab;
  String? _error;
  bool _teamLoaded = false;

  bool _team(AgencyAccess? access) => LeaseAccess.canWrite(access);

  Future<void> _reload(bool team) async {
    final viewModel = context.read<LeaseViewModel>();
    final futures = <Future<void>>[viewModel.load()];
    if (team) {
      futures
        ..add(context.read<LeaseDocumentsViewModel>().load())
        ..add(context.read<LeaseFollowUpViewModel>().load());
    }
    await Future.wait(futures);
  }

  Future<void> _push(String route, Object arguments, bool team) async {
    setState(() => _error = null);
    final done = await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: arguments,
    );
    if (mounted && done == true) await _reload(team);
  }

  Future<void> _openAction(LeaseActionArgs args, bool team) =>
      _push(RouteName.agencyLeaseAction, args, team);

  Future<void> _menu(Lease lease, bool team) async {
    final entry = await showLeaseActionsMenu(context, leaseMenuEntries(lease));
    if (entry == null || !mounted) return;
    final kind = entry.kind;
    if (kind == null) {
      await _push(
        RouteName.agencyLeaseForm,
        LeaseFormArgs(leaseId: lease.id),
        team,
      );
    } else {
      await _openAction(LeaseActionArgs(kind: kind, leaseId: lease.id), team);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final team = _team(access);
    final today = context.read<AppClock>().now();
    if (team && !_teamLoaded) {
      _teamLoaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(context.read<LeaseDocumentsViewModel>().load());
        unawaited(context.read<LeaseFollowUpViewModel>().load());
      });
    }
    final view = viewModel.state.dataOrNull;
    final lease = view?.lease;
    final labels = [
      'Résumé',
      'Loyer',
      'Parties',
      'Lots',
      if (team) ...['Documents', 'Suivi'],
    ];
    final tab = _tab < labels.length ? _tab : 0;
    return SubPageScaffold(
      title: lease == null ? 'Bail' : 'Bail ${lease.reference}',
      fallbackRoute: RouteName.agencyLeasesHome,
      action: team && lease != null && leaseMenuEntries(lease).isNotEmpty
          ? AppIconButton(
              icon: Icons.more_horiz_rounded,
              tooltip: 'Actions sur le bail',
              onPressed: () => _menu(lease, team),
            )
          : null,
      bottom: lease == null
          ? null
          : UnderlineTabs(
              labels: labels,
              selectedIndex: tab,
              onChanged: (index) => setState(() => _tab = index),
            ),
      footer: team && lease != null && lease.canSign
          ? AppButton(
              label: 'Signer le bail',
              expanded: true,
              onPressed: () => _openAction(
                LeaseActionArgs(kind: LeaseActionKind.sign, leaseId: lease.id),
                team,
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => _reload(team),
        child: AsyncBody<LeaseView>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, view) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              LeaseHeader(lease: view.lease, today: today),
              if (!team && access != null) ...[
                const SizedBox(height: AppSpacing.md),
                const InlineMessage(
                  message: 'Lecture seule : votre rôle ne permet pas de modifier les baux.',
                  tone: PillTone.info,
                ),
              ],
              if (_error case final message?) ...[
                const SizedBox(height: AppSpacing.md),
                InlineMessage(message: message),
              ],
              const SizedBox(height: AppSpacing.section),
              _content(context, view, labels[tab], team, today),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    LeaseView view,
    String label,
    bool team,
    DateTime today,
  ) {
    final lease = view.lease;
    final viewModel = context.read<LeaseViewModel>();
    return switch (label) {
      'Loyer' => LeaseRentTab(
        view: view,
        canWrite: team,
        onAction: (kind) =>
            _openAction(LeaseActionArgs(kind: kind, leaseId: lease.id), team),
      ),
      'Parties' => LeasePartiesTab(
        lease: lease,
        today: today,
        canWrite: team,
        onAction: (kind) =>
            _openAction(LeaseActionArgs(kind: kind, leaseId: lease.id), team),
        onEnd: (line) => _openAction(
          LeaseActionArgs(
            kind: LeaseActionKind.endParty,
            leaseId: lease.id,
            targetId: line.id,
          ),
          team,
        ),
      ),
      'Lots' => LeaseUnitsTab(
        lease: lease,
        today: today,
        canWrite: team,
        onAction: (kind) =>
            _openAction(LeaseActionArgs(kind: kind, leaseId: lease.id), team),
        onEnd: (line) => _openAction(
          LeaseActionArgs(
            kind: LeaseActionKind.endUnit,
            leaseId: lease.id,
            targetId: line.id,
          ),
          team,
        ),
        onOpen: (line) => Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyUnit,
          arguments: ResourceArgs(line.unit.id),
        ),
      ),
      'Documents' => LeaseDocumentsTab(
        organization: viewModel.organization,
        lease: lease,
        canWrite: team,
        onAction: (kind) =>
            _openAction(LeaseActionArgs(kind: kind, leaseId: lease.id), team),
        onFailure: (message) => setState(() => _error = message),
      ),
      'Suivi' => LeaseFollowUpTab(
        organization: viewModel.organization,
        lease: lease,
        canWrite: team,
        onAction: (args) => _openAction(args, team),
        onFailure: (message) => setState(() => _error = message),
        onSuccess: (message) =>
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message))),
      ),
      _ => LeaseSummaryTab(lease: lease),
    };
  }
}
