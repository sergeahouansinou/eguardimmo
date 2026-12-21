import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';

extension MemberStatusTone on MemberStatus {
  PillTone get tone => switch (this) {
    MemberStatus.invited => PillTone.info,
    MemberStatus.active => PillTone.success,
    MemberStatus.disabled => PillTone.warning,
  };
}

extension TwoFactorTone on TwoFactorState {
  PillTone get tone => switch (this) {
    TwoFactorState.enabled => PillTone.success,
    TwoFactorState.disabled => PillTone.warning,
    TwoFactorState.pending => PillTone.neutral,
  };

  String get sentence => 'Double authentification $label';

  String get capitalized => '${label[0].toUpperCase()}${label.substring(1)}';
}

extension MemberPresentation on TeamMember {
  String get displayName => isSelf ? '$fullName (vous)' : fullName;

  String get activityNote => switch (status) {
    MemberStatus.invited =>
      invitedAt == null
          ? 'Invitation en attente'
          : 'Invité le ${Formatters.dateLong(invitedAt!.toLocal())}',
    _ =>
      lastLoginAt == null
          ? 'Jamais connecté'
          : 'Connecté le ${Formatters.dateLong(lastLoginAt!.toLocal())}',
  };
}

String plural(int count, String one, String many) =>
    '$count ${count > 1 ? many : one}';
