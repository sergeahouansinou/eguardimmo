import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_style.dart';
import '../models/role_matrix.dart';
import '../models/team_enums.dart';

extension RolePresentation on MemberRole {
  AgTone get tone => switch (this) {
    MemberRole.owner => AgTone.warn,
    MemberRole.admin => AgTone.info,
    MemberRole.manager => AgTone.ok,
    MemberRole.accountant => AgTone.accent,
  };

  Color get pillBackground => switch (this) {
    MemberRole.owner => AgC.warnTint,
    MemberRole.admin => EgBrightness.pick(
      const Color(0xFFF1F9FB),
      EgTokens.darkActionSubtle,
    ),
    MemberRole.manager => AgC.okTint,
    MemberRole.accountant => const Color(0x1F1A6F84),
  };

  IconData get icon => switch (this) {
    MemberRole.owner => const IconData(0xf7d0, fontFamily: 'AuthIcons'),
    MemberRole.admin => const IconData(0xf43d, fontFamily: 'AuthIcons'),
    MemberRole.manager => const IconData(0xf639, fontFamily: 'AuthIcons'),
    MemberRole.accountant => const IconData(0xf8ea, fontFamily: 'AuthIcons'),
  };

  String get shortDescription => switch (this) {
    MemberRole.owner => 'Compte créateur, non modifiable',
    MemberRole.admin => 'Mêmes droits que le titulaire',
    MemberRole.manager => 'Mandats, biens, baux, loyers, interventions',
    MemberRole.accountant => 'Finances, banque, reversements, comptes rendus',
  };

  String get description => switch (this) {
    MemberRole.owner =>
      'Compte créateur : ne peut être ni retiré, ni désactivé.',
    MemberRole.admin =>
      'Mêmes droits que le titulaire, clôture des reversements comprise',
    MemberRole.manager =>
      'Mandats, biens, baux, loyers, interventions et préparation des '
          'reversements',
    MemberRole.accountant =>
      'Finances, banque, reversements et comptes rendus ; le reste en lecture',
  };
}

extension AccessLevelPresentation on AccessLevel {
  String get viewLabel => switch (this) {
    AccessLevel.none => 'Aucun',
    AccessLevel.read => 'Lecture',
    AccessLevel.prepare => 'Préparation',
    AccessLevel.write => 'Modification',
    AccessLevel.writeTwoFactor => 'Modification · 2FA',
  };

  AgTone get tone => switch (this) {
    AccessLevel.none => AgTone.neutral,
    AccessLevel.read => AgTone.info,
    AccessLevel.prepare => AgTone.accent,
    AccessLevel.write || AccessLevel.writeTwoFactor => AgTone.ok,
  };
}
