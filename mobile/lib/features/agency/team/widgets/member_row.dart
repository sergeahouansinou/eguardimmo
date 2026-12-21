import 'package:flutter/material.dart';

import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/team_member.dart';
import 'member_presentation.dart';

class const MemberRow({
  super.key,
  required final TeamMember member,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RegisterRow(
    icon: Icons.person_outline_rounded,
    title: member.displayName,
    subtitle:
        '${member.email}\n${member.role.label} · ${member.twoFactor.sentence}',
    status: StatusPill(label: member.status.label, tone: member.status.tone),
    note: member.activityNote,
    onTap: onTap,
  );
}
