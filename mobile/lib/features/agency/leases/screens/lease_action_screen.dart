import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/lease_action_args.dart';
import '../models/lease_detail.dart';
import '../viewmodels/lease_viewmodel.dart';
import '../widgets/actions/lease_basic_forms.dart';
import '../widgets/actions/lease_end_forms.dart';
import '../widgets/actions/lease_follow_up_forms.dart';
import '../widgets/actions/lease_party_unit_forms.dart';
import '../widgets/actions/lease_revision_form.dart';

class const LeaseActionScreen({super.key, required final LeaseActionArgs args})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseViewModel>();
    final view = viewModel.state.dataOrNull;
    if (view == null) {
      return SubPageScaffold(
        title: args.kind.title,
        fallbackRoute: RouteName.agencyLeasesHome,
        body: AsyncBody<LeaseView>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, view) => const SizedBox.shrink(),
        ),
      );
    }
    final lease = view.lease;
    final target = args.targetId ?? '';
    return switch (args.kind) {
      LeaseActionKind.sign => SignLeaseForm(lease: lease),
      LeaseActionKind.cancel ||
      LeaseActionKind.archive ||
      LeaseActionKind.restore => ConfirmLeaseForm(kind: args.kind),
      LeaseActionKind.duplicate => DuplicateLeaseForm(lease: lease),
      LeaseActionKind.revision ||
      LeaseActionKind.amendment ||
      LeaseActionKind.correction => LeaseRevisionForm(
        view: view,
        kind: args.kind,
      ),
      LeaseActionKind.notice => LeaseNoticeForm(
        lease: lease,
        noticeRequestId: args.noticeRequestId,
      ),
      LeaseActionKind.terminate => LeaseTerminateForm(lease: lease),
      LeaseActionKind.renew => LeaseRenewForm(view: view),
      LeaseActionKind.addParty => AddLeasePartyForm(lease: lease),
      LeaseActionKind.endParty => EndLeasePartyForm(
        lease: lease,
        lineId: target,
        noticeRequestId: args.noticeRequestId,
      ),
      LeaseActionKind.addUnit => AddLeaseUnitForm(lease: lease),
      LeaseActionKind.endUnit => EndLeaseUnitForm(lease: lease, lineId: target),
      LeaseActionKind.acknowledgeNotice => AcknowledgeNoticeForm(
        requestId: target,
      ),
      LeaseActionKind.acceptInsurance => InsuranceDecisionForm(
        submissionId: target,
        accept: true,
      ),
      LeaseActionKind.rejectInsurance => InsuranceDecisionForm(
        submissionId: target,
        accept: false,
      ),
      LeaseActionKind.shareDocument => ShareDocumentForm(lease: lease),
    };
  }
}
