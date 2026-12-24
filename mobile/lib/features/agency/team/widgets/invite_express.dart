import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../org_ui/ag_express_bar.dart';
import '../../org_ui/ag_overlays.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../viewmodels/invite_form.dart';

const _pasteIcon = IconData(0xf632, fontFamily: 'AuthIcons');
const _copyIcon = IconData(0xf634, fontFamily: 'AuthIcons');

/// Barre « Remplir plus vite » des formulaires d'invitation : coller une
/// adresse, copier le rôle d'un collaborateur, annuler. L'action « Contacts »
/// de la planche manque : elle suppose un accès au carnet d'adresses.
class const InviteExpressBar({
  super.key,
  required final InviteFormController form,
  required final List<TeamMember> members,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) => AgExpressBar(
        actions: [
          AgExpressAction(
            icon: _pasteIcon,
            label: 'Coller',
            onTap: () => _paste(context),
          ),
          AgExpressAction(
            icon: _copyIcon,
            label: 'Copier un accès',
            onTap: () => _copyAccess(context),
          ),
        ],
        message: form.expressMessage,
        onUndo: form.undo,
      ),
    );
  }

  Future<void> _paste(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!context.mounted) return;
    if (form.pasteFrom(data?.text ?? '') == null) {
      agToast(
        context,
        'Aucune adresse e-mail dans le presse-papiers.',
        warning: true,
      );
    }
  }

  Future<void> _copyAccess(BuildContext context) async {
    final sources = [
      for (final member in members)
        if (member.role != MemberRole.owner) member,
    ];
    final picked = await showAgSheet<TeamMember>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AgSheetTitle(title: 'Copier les accès de'),
          if (sources.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Text('Aucun collaborateur dont copier les accès.'),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final member in sources)
                      AgSheetOption(
                        label: member.fullName,
                        description: '${member.role.label} · ${member.email}',
                        onTap: () => Navigator.of(sheet).pop(member),
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (picked != null) form.copyAccessOf(picked);
  }
}
