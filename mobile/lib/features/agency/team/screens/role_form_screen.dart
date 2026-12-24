import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_dock.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_enums.dart';
import '../viewmodels/access_editor.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/access_editor_list.dart';
import '../widgets/rights_gate.dart';

const _nameMax = 60;
const unsupportedRole =
    'Les rôles personnalisés ne sont pas pris en charge par le serveur : '
    'aucun rôle n’a été créé.';

const _bases = <(int, String, MemberRole?)>[
  (0, 'Aucun', null),
  (1, 'Gestionnaire', MemberRole.manager),
  (2, 'Comptable', MemberRole.accountant),
];

/// Planche 171 : création d'un rôle personnalisé. Le serveur n'en gère pas :
/// l'enregistrement est refusé avec un message honnête.
class const RoleFormScreen({super.key}) extends StatefulWidget {
  @override
  State<RoleFormScreen> createState() => _RoleFormScreenState();
}

class _RoleFormScreenState() extends State<RoleFormScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  AccessEditorController? _editor;
  int _base = 0;
  bool _tried = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final matrix = context.watch<TeamRightsViewModel>().state.dataOrNull;
    if (matrix != null && _editor == null) {
      _editor = AccessEditorController(matrix)..open(const [0]);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _editor?.dispose();
    super.dispose();
  }

  String? get _nameError => _tried && _name.text.trim().isEmpty
      ? 'Le nom du rôle est obligatoire.'
      : null;

  void _pickBase(int index, MemberRole? role) {
    setState(() => _base = index);
    _editor?.startFrom(role);
  }

  void _save() {
    final editor = _editor;
    if (editor == null) return;
    setState(() => _tried = true);
    if (_name.text.trim().isEmpty) return;
    if (editor.count == 0) {
      editor.fail('Accordez au moins un accès à ce rôle.');
      return;
    }
    editor.fail(unsupportedRole);
    agToast(context, unsupportedRole, warning: true);
  }

  @override
  Widget build(BuildContext context) {
    final editor = _editor;
    return AgPage(
      title: 'Nouveau rôle',
      dock: AgDock(
        primary: AgButton(
          label: 'Créer le rôle',
          onPressed: editor == null ? null : _save,
        ),
      ),
      children: [
        AgFieldSet(
          children: [
            AgFieldRow(
              label: 'Nom du rôle',
              required: true,
              error: _nameError,
              child: AgTextInput(
                controller: _name,
                placeholder: 'Ex : Assistant de gestion',
                semanticLabel: 'Nom du rôle',
                maxLength: _nameMax,
                invalid: _nameError != null,
                capitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
              ),
            ),
            AgFieldRow(
              label: 'Description',
              stacked: true,
              child: AgTextInput(
                controller: _description,
                placeholder: 'Décrivez les responsabilités de ce rôle',
                semanticLabel: 'Description',
                maxLines: 3,
                maxLength: 300,
                capitalization: TextCapitalization.sentences,
              ),
            ),
            AgFieldRow(
              label: 'Partir des droits de',
              stacked: true,
              child: AgSegments<int>(
                semanticLabel: 'Partir des droits de',
                selected: _base,
                onSelected: (index) => _pickBase(index, _bases[index].$3),
                options: [for (final base in _bases) (base.$1, base.$2)],
              ),
            ),
          ],
        ),
        RightsGate(
          builder: (context, matrix) => editor == null
              ? const SizedBox.shrink()
              : _Editor(editor: editor),
        ),
      ],
    );
  }
}

class const _Editor({required final AccessEditorController editor})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          AgSection(
            title: 'Accès du rôle',
            trailing: Text('${editor.count} accès', style: AgText.tiny),
          ),
          const AccessLegend(),
          AccessEditorList(controller: editor),
          if (editor.error case final error?) Text(error, style: AgText.error),
        ],
      ),
    );
  }
}
