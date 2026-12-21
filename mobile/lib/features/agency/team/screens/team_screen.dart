import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/members_tab.dart';
import '../widgets/roles_tab.dart';
import '../widgets/team_sheets.dart';

class const TeamScreen({super.key}) extends StatefulWidget {
  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState() extends State<TeamScreen> {
  int _tab = 0;

  Future<void> _invite() async {
    final invited = await showInviteSheet(
      context,
      context.read<TeamViewModel>(),
    );
    if (invited && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Invitation envoyée.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage =
        context.watch<TeamRightsViewModel>().state.dataOrNull?.canManageTeam ??
        false;
    return SubPageScaffold(
      title: 'Équipe et rôles',
      fallbackRoute: RouteName.agencyMenu,
      bottom: UnderlineTabs(
        labels: const ['Membres', 'Rôles et droits'],
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      footer: canManage && _tab == 0
          ? AppButton(
              label: 'Inviter un membre',
              expanded: true,
              onPressed: _invite,
            )
          : null,
      body: _tab == 0 ? const MembersTab() : const RolesTab(),
    );
  }
}
