import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/role_groups.dart';
import '../models/role_matrix.dart';
import '../models/team_enums.dart';
import '../viewmodels/access_editor.dart';
import 'access_editor_list.dart';
import 'role_presentation.dart';

/// Feuille « Personnaliser les accès » (planche 172). Le serveur n'enregistre
/// pas d'accès propres à un membre : toute modification refusée est dite
/// telle quelle, rien n'est présenté comme enregistré.
Future<void> showAccessSheet(
  BuildContext context, {
  required RoleMatrix matrix,
  required MemberRole role,
}) => showAgSheet<void>(
  context,
  maxHeightFactor: .9,
  builder: (_) => _AccessSheet(matrix: matrix, role: role),
);

class const _AccessSheet({
  required final RoleMatrix matrix,
  required final MemberRole role,
}) extends StatefulWidget {
  @override
  State<_AccessSheet> createState() => _AccessSheetState();
}

class _AccessSheetState() extends State<_AccessSheet> {
  late final _editor = AccessEditorController(widget.matrix, base: widget.role)
    ..open(const [0, 8]);

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_editor.scope == EditorScope.selected) {
      _editor.fail(AccessEditorController.unsupportedScope);
    } else if (_editor.differsFrom(widget.role)) {
      _editor.fail(AccessEditorController.unsupportedAccess);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: double.infinity,
      child: ListenableBuilder(
        listenable: _editor,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            AgSheetHeader(
              title: 'Personnaliser les accès',
              subtitle: 'Rôle : ${widget.role.label}',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  AgFieldSet(
                    children: [
                      AgFieldRow(
                        label: 'Périmètre',
                        stacked: true,
                        child: AgSegments<EditorScope>(
                          semanticLabel: 'Périmètre',
                          selected: _editor.scope,
                          onSelected: _editor.pickScope,
                          options: [
                            for (final scope in EditorScope.values)
                              (scope, scope.label),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_editor.scope == EditorScope.selected)
                    AgNote(
                      icon: AgIcons.warning,
                      color: AgC.error,
                      text:
                          'Le périmètre « biens sélectionnés » n’est pas '
                          'appliqué par le serveur : le collaborateur verrait '
                          'tous les biens. Utilisez « Tous les biens ».',
                    ),
                ],
              ),
            ),
            const AccessLegend(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AccessEditorList(controller: _editor),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: EgBrightness.pick(
                      const Color(0xFFD9E1E3),
                      EgTokens.darkBorderDefault,
                    ),
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    if (_editor.error case final error?)
                      Text(error, style: AgText.error),
                    AgButton(
                      label: 'Confirmer (${_editor.count} accès)',
                      onPressed: _confirm,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Feuille « Accès du rôle » (planche 170) : tous les domaines d'un rôle
/// avec leur niveau, tels que le serveur les décrit.
Future<void> showRoleAccessSheet(
  BuildContext context, {
  required RoleMatrix matrix,
  required MemberRole role,
}) => showAgSheet<void>(
  context,
  maxHeightFactor: .84,
  builder: (_) => _RoleAccessSheet(matrix: matrix, role: role),
);

class const _RoleAccessSheet({
  required final RoleMatrix matrix,
  required final MemberRole role,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final groups = groupDomains(matrix.domains);
    return SizedBox(
      height: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AgSheetHeader(
            title: 'Accès du rôle',
            subtitle: '${role.label} · ${matrix.accessCount(role.wire)} accès',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                for (final group in groups) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 2),
                    child: Semantics(
                      header: true,
                      child: Text(
                        group.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AgC.muted,
                        ),
                      ),
                    ),
                  ),
                  for (final domain in group.domains)
                    _AccessRow(
                      label: domain.label,
                      level: domain.accessOf(role.wire),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _AccessRow({
  required final String label,
  required final AccessLevel level,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AgC.line)),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          AgBadge(label: level.viewLabel, tone: level.tone),
        ],
      ),
    );
  }
}
