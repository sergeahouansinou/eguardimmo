import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../../../core/theme/brightness.dart';
import '../../../../org_ui/ag_style.dart';

const _resend = IconData(0xf422, fontFamily: 'AuthIcons');

/// Pied de la planche 180 en transfert en cours : deux actions texte à parts
/// égales dans le verre du pied flottant.
class const TransferPendingDock({
  super.key,
  required final VoidCallback onResend,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(29),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(29),
            border: Border.all(
              color: EgBrightness.pick(
                const Color(0x1F14202A),
                const Color(0x1FFFFFFF),
              ),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                EgBrightness.pick(
                  const Color(0xB8FFFFFF),
                  const Color(0xB81F1F1F),
                ),
                EgBrightness.pick(
                  const Color(0x80FFFFFF),
                  const Color(0x801F1F1F),
                ),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Row(
              spacing: 2,
              children: [
                Expanded(
                  child: _DockAction(
                    label: 'Renvoyer l’invitation',
                    icon: _resend,
                    color: AgC.accentDark,
                    onTap: onResend,
                  ),
                ),
                Expanded(
                  child: _DockAction(
                    label: 'Annuler le transfert',
                    color: AgC.error,
                    onTap: onCancel,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _DockAction({
  required final String label,
  required final Color color,
  required final VoidCallback onTap,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 1,
              children: [
                if (icon != null) Icon(icon, size: 18, color: color),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 13 / 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
