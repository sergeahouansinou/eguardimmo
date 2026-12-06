import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/status_pill.dart';
import '../models/tenant_intervention.dart';

PillTone requestTone(RequestState state) => switch (state) {
  RequestState.reported => PillTone.info,
  RequestState.inProgress => PillTone.warning,
  RequestState.done => PillTone.success,
  RequestState.declined || RequestState.cancelled => PillTone.neutral,
};

class const RequestCard({
  super.key,
  required final TenantIntervention request,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final visit = request.nextVisit;
    return RegisterRow(
      icon: Icons.handyman_outlined,
      iconTone: requestTone(request.state),
      title: request.title,
      subtitle: [
        request.reference,
        ?request.natureLabel,
        'signalée le ${Formatters.dateLong(request.reportedOn)}',
      ].join(' · '),
      status: StatusPill(
        label: request.state.label,
        tone: requestTone(request.state),
      ),
      note: visit == null
          ? null
          : 'Visite le ${Formatters.dateLong(visit.scheduledOn)}, ${slotLabel(visit.slot)}',
      onTap: onTap,
    );
  }
}
