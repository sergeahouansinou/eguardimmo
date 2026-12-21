import 'package:eguardimmo/features/agency/team/models/domain_labels.dart';
import 'package:eguardimmo/features/agency/team/models/role_matrix.dart';
import 'package:eguardimmo/features/agency/team/models/team_commands.dart';
import 'package:eguardimmo/features/agency/team/models/team_enums.dart';
import 'package:eguardimmo/features/agency/team/models/team_member.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';

void main() {
  test('la liste de l’équipe est lue telle que le serveur la sert', () {
    final roster = TeamRoster.fromJson(apiFixture('team/members'));
    expect(roster.members, hasLength(4));
    expect(roster.seatLimit, 5);
    expect(roster.self?.civility, Civility.mrs);
    expect(roster.self?.jobTitle, 'Directrice');
    final invited = roster.members[2];
    expect(invited.status, MemberStatus.invited);
    expect(invited.twoFactor, TwoFactorState.pending);
    expect(invited.lastLoginAt, isNull);
  });

  test('sièges illimités : seat_limit null est lu', () {
    final roster = TeamRoster.fromJson(apiFixture('team/members_unlimited'));
    expect(roster.seatLimit, isNull);
    expect(roster.twoFactorRequired, isTrue);
  });

  test(
    'une réponse sans seat_limit est refusée plutôt que lue en illimité',
    () {
      expect(
        () => TeamRoster.fromJson({
          'data': <Object?>[],
          'meta': {'two_factor_required': false},
        }),
        throwsFormatException,
      );
    },
  );

  test('un rôle inconnu dans la liste lève une erreur de format', () {
    final json = apiObject('team/members');
    ((json['data']! as List<Object?>).first! as Map<String, Object?>)['role'] =
        'inconnu';
    expect(() => TeamRoster.fromJson(json), throwsFormatException);
  });

  test('un membre mis à jour reprend sa place selon son rôle', () {
    final roster = TeamRoster.fromJson(apiFixture('team/members'));
    final admin = roster.members[1];
    final promoted = TeamMember.fromJson({
      ...(apiObject('team/member_role_changed')['data']!
          as Map<String, Object?>),
    });
    final next = roster.upsert(promoted);
    expect(next.members.map((m) => m.role.wire), [
      'owner',
      'manager',
      'manager',
      'accountant',
    ]);
    expect(next.byId(admin.id)?.role, MemberRole.manager);
    expect(next.without(admin.id).members, hasLength(3));
  });

  test('la matrice : droit d’écrire l’équipe selon le rôle courant', () {
    final owner = RoleMatrix.fromJson(
      apiObject('team/roles_owner')['data']! as Map<String, Object?>,
    );
    final accountant = RoleMatrix.fromJson(
      apiObject('agency/roles_accountant')['data']! as Map<String, Object?>,
    );
    expect(owner.canManageTeam, isTrue);
    expect(accountant.canManageTeam, isFalse);
    expect(accountant.currentRoleLabel, 'Comptable');
  });

  test('sans domaine « team », aucun droit d’écriture n’est supposé', () {
    final matrix = RoleMatrix.fromJson({
      'current_role': 'owner',
      'domains': <Object?>[],
    });
    expect(matrix.canManageTeam, isFalse);
  });

  test('libellés de domaines : table connue et clé inconnue telle quelle', () {
    expect(DomainLabels.of('campaigns_send'), 'Envoi des diffusions');
    expect(
      DomainLabels.of('subscription_billing'),
      'Facturation de l’abonnement',
    );
    expect(
      DomainLabels.of('quelque_chose_de_nouveau'),
      'quelque_chose_de_nouveau',
    );
  });

  test('toutes les clés de la matrice réelle ont un libellé français', () {
    final matrix = RoleMatrix.fromJson(
      apiObject('team/roles_owner')['data']! as Map<String, Object?>,
    );
    final missing = [
      for (final domain in matrix.domains)
        if (domain.label == domain.key) domain.key,
    ];
    expect(missing, isEmpty);
  });

  test('niveaux traduits, niveau inconnu conservé', () {
    expect(AccessLevel.labelOf('none'), 'Aucun');
    expect(AccessLevel.labelOf('read'), 'Lecture');
    expect(AccessLevel.labelOf('prepare'), 'Préparation');
    expect(AccessLevel.labelOf('write'), 'Écriture');
    expect(
      AccessLevel.labelOf('write_two_factor'),
      'Écriture avec double authentification',
    );
    expect(AccessLevel.labelOf('futur'), 'futur');
  });

  test('corps d’invitation et de profil', () {
    expect(
      const InviteCommand(
        email: 'a@b.fr',
        firstName: 'A',
        lastName: 'B',
        role: MemberRole.admin,
      ).toJson(),
      {
        'email': 'a@b.fr',
        'first_name': 'A',
        'last_name': 'B',
        'role': 'admin',
        'scope': {'type': 'all'},
      },
    );
    expect(const ProfileCommand(firstName: 'A', lastName: 'B').toJson(), {
      'first_name': 'A',
      'last_name': 'B',
      'civility': null,
      'job_title': null,
    });
  });
}
