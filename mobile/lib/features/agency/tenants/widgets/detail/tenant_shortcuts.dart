import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';
import '../tenant_icons.dart';

class const TenantShortcuts({
  super.key,
  required final VoidCallback? onCall,
  required final VoidCallback? onMail,
  required final VoidCallback? onCollect,
  required final VoidCallback? onNewLease,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: _Shortcut(
          icon: TenantIcons.phone,
          label: 'Appeler',
          onTap: onCall,
        ),
      ),
      Expanded(
        child: _Shortcut(
          icon: TenantIcons.tenantAccess,
          label: 'E-mail',
          onTap: onMail,
        ),
      ),
      Expanded(
        child: _Shortcut(
          icon: TenantIcons.collect,
          label: 'Encaisser',
          onTap: onCollect,
        ),
      ),
      Expanded(
        child: _Shortcut(
          icon: TenantIcons.newLease,
          label: 'Nouveau bail',
          onTap: onNewLease,
        ),
      ),
    ],
  );
}

class const _Shortcut({
  required final IconData icon,
  required final String label,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            spacing: 6,
            children: [
              Icon(
                icon,
                size: 22,
                color: enabled ? KitColors.okDark : KitColors.disabledText,
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w600,
                  color: enabled ? KitColors.text : KitColors.disabledText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const TenantOccupiedCard({
  super.key,
  required final String title,
  required final String? subtitle,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Logement occupé : $title',
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: KitColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: KitColors.border),
        ),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: KitColors.accentTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                TenantIcons.lease,
                size: 26,
                color: KitColors.accentDark,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: KitColors.text,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.label.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(KitIcons.chevronRight, size: 16, color: KitColors.muted),
          ],
        ),
      ),
    ),
  );
}
