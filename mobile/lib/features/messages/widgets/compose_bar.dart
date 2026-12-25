import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Barre de saisie `.cmp` : joindre, champ en pilule avec l'appareil photo,
/// puis envoyer (atténué tant que le message est vide).
class const ComposeBar({
  super.key,
  required final TextEditingController controller,
  required final bool canSend,
  required final bool sending,
  required final bool canAttach,
  required final VoidCallback onSend,
  required final VoidCallback onAttach,
  required final VoidCallback onShoot,
  final int maxLength = 5000,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(6, 8, 10, pad > 0 ? pad : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (canAttach)
            SizedBox(
              width: 40,
              child: PlancheIconButton(
                icon: PlancheIcons.plus,
                label: 'Joindre une photo ou un fichier',
                iconSize: 24,
                tone: PlancheIconTone.accent,
                onPressed: sending ? null : onAttach,
              ),
            )
          else
            const SizedBox(width: 10),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.only(left: 14),
              decoration: BoxDecoration(
                color: PlancheColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: PlancheColors.box),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      textField: true,
                      label: 'Écrire un message',
                      child: TextField(
                        controller: controller,
                        enabled: !sending,
                        maxLength: maxLength,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => onSend(),
                        style: PlancheText.input,
                        cursorColor: PlancheColors.accent,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          counterText: '',
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          hintText: 'Écrire un message…',
                          hintStyle: PlancheText.input.copyWith(
                            color: PlancheColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (canAttach)
                    PlancheIconButton(
                      icon: PlancheIcons.camera,
                      label: 'Prendre une photo',
                      onPressed: sending ? null : onShoot,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            enabled: canSend && !sending,
            label: 'Envoyer',
            excludeSemantics: true,
            child: PlancheTappable(
              onTap: sending ? null : onSend,
              minWidth: 44,
              minHeight: 44,
              focusRadius: 22,
              builder: (context, pressed) => Opacity(
                opacity: canSend ? 1 : .45,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: PlancheColors.accentFill,
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                  child: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: PlancheColors.onAccent,
                          ),
                        )
                      : const Icon(
                          PlancheIcons.arrowUp,
                          size: 22,
                          color: PlancheColors.onAccent,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
