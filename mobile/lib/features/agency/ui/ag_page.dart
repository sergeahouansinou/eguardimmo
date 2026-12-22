import 'package:flutter/material.dart';

import '../../sebook/widgets/detail/detail_top_bar.dart';
import 'ag_root_header.dart';
import 'ag_style.dart';

/// Page d'une planche agence : barre fine (retour, titre centré, actions) ou,
/// pour un écran racine, en-tête de compte et grand titre ; contenu espacé de
/// 12 px entre blocs ; pied flottant facultatif posé par-dessus.
class const AgPage({
  super.key,
  required final String title,
  required final List<Widget> children,
  final List<Widget> actions = const [],
  final Widget? dock,
  final bool root = false,
  final Widget? titleTrailing,
  final Widget? header,
  final VoidCallback? onBack,
  final EdgeInsets padding = const EdgeInsets.fromLTRB(
    AgLayout.gutter,
    4,
    AgLayout.gutter,
    16,
  ),
  final ScrollController? controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    final reserve = dock == null ? safe : AgLayout.dockReserve + safe;
    final body = ListView.separated(
      controller: controller,
      padding: padding.copyWith(bottom: padding.bottom + reserve),
      itemCount: children.length + (root ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AgLayout.gap),
      itemBuilder: (context, index) {
        if (root && index == 0) {
          return AgBigTitle(title: title, trailing: titleTrailing);
        }
        return children[index - (root ? 1 : 0)];
      },
    );
    return Scaffold(
      backgroundColor: AgC.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (root)
              header ?? AgRootHeader(actions: actions)
            else
              DetailHeader(
                title: title,
                onBack: onBack ?? () => Navigator.of(context).maybePop(),
                actions: actions.isEmpty
                    ? const [SizedBox(width: 44)]
                    : actions,
              ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: body),
                  if (dock case final dock?)
                    Positioned(
                      left: AgLayout.dockInset,
                      right: AgLayout.dockInset,
                      bottom: safe.clamp(12.0, 24.0),
                      child: dock,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grand titre d'un écran racine, avec un contrôle facultatif à droite
/// (select de statut).
class const AgBigTitle({
  super.key,
  required final String title,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AgText.bigTitle,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
