import 'package:flutter/material.dart';

import '../../../sebook/widgets/home/home_style.dart';
import '../../../sebook/widgets/public/public_register.dart';
import '../../../sebook/widgets/public/public_style.dart';
import 'account_style.dart';

/// Titre de groupe (`.sech`) suivi du cadre blanc de ses lignes (`.grp`).
class const AccountGroup({
  super.key,
  required final String title,
  required final List<Widget> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        PublicSectionTitle(title: title),
        PublicRegister(children: rows),
      ],
    );
  }
}

/// Ligne de réglage (`.li`) : icône d'accent, libellé, repère facultatif
/// (compteur, mention ou badge) et chevron.
class const AccountRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final String? semanticLabel,
  final Widget? trailing,
  final bool danger = false,
  final bool chevron = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = danger ? HomeColors.error : HomeColors.accent;
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              spacing: 12,
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: Icon(icon, size: 20, color: color),
                ),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      color: danger ? HomeColors.error : HomeColors.text,
                    ),
                  ),
                ),
                if (trailing case final tag?) Flexible(child: tag),
                if (chevron)
                  const Icon(
                    AccountIcons.chevron,
                    size: 14,
                    color: HomeColors.muted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pastille de compteur rouge (`.nb`) ; au-delà de 99, « 99+ ».
class const AccountCountBadge({super.key, required final int count})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HomeColors.error,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          fontSize: 11,
          height: 20 / 11,
          fontWeight: FontWeight.w700,
          color: HomeColors.white,
        ),
      ),
    );
  }
}

/// Mention d'attention (`bd wa`) : « 1 à payer ».
class const AccountTag({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: PublicColors.track,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          color: PublicColors.dark,
        ),
      ),
    );
  }
}

/// Badge « Pro » (`.pro`) de la ligne « Devenir Pro ».
class const AccountProBadge({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: HomeColors.accent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              Icon(AccountIcons.star, size: 12, color: HomeColors.white),
              Text(
                'Pro',
                style: TextStyle(
                  fontSize: 11,
                  height: 14 / 11,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dernier groupe, sans titre : déconnexion et suppression du compte.
class const AccountDangerGroup({
  super.key,
  required final bool signingOut,
  required final VoidCallback onSignOut,
  required final VoidCallback onDelete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: PublicRegister(
        children: [
          AccountRow(
            icon: AccountIcons.signOut,
            label: 'Déconnexion',
            danger: true,
            onTap: signingOut ? () {} : onSignOut,
          ),
          AccountRow(
            icon: AccountIcons.deleteAccount,
            label: 'Supprimer mon compte',
            danger: true,
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}
