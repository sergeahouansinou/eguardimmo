import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenant_party.dart';
import '../../models/tenant_receipts.dart';
import '../../models/tenant_summary.dart';
import '../tenant_atoms.dart';
import '../tenant_icons.dart';

String tenantStateLabel(TenantState state) => switch (state) {
  TenantState.running => 'En cours',
  TenantState.notice => 'Préavis',
  TenantState.upcoming => 'À venir',
  TenantState.ended => 'Terminé',
  TenantState.noLease => 'Sans bail',
};

class const TenantHero({
  super.key,
  required final TenantProfile profile,
  required final TenantState state,
  final bool compact = false,
  final String? subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final phone = profile.primary(ContactType.phone)?.value;
    final email = profile.primary(ContactType.email)?.value;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final pill = TenantStatePill(
      label: tenantStateLabel(state),
      active: state == TenantState.running || state == TenantState.notice,
    );
    return Row(
      spacing: 12,
      children: [
        TenantAvatar(
          initials: kitInitials(profile.displayName),
          size: compact ? 48 : 56,
          fontSize: compact ? 17 : 19,
          tinted: true,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 16 : 17,
                  height: 22 / (compact ? 16 : 17),
                  fontWeight: FontWeight.w600,
                  color: KitColors.text,
                ),
              ),
              if (compact)
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.label.copyWith(fontWeight: FontWeight.w400),
                  )
                else
                  const SizedBox.shrink()
              else ...[
                if (phone != null)
                  _ContactLine(icon: TenantIcons.phone, text: phone),
                if (email != null)
                  _ContactLine(icon: TenantIcons.tenantAccess, text: email),
              ],
              if (large)
                Padding(padding: const EdgeInsets.only(top: 4), child: pill),
            ],
          ),
        ),
        if (!large) pill,
      ],
    );
  }
}

class const _ContactLine({
  required final IconData icon,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 5,
    children: [
      Icon(icon, size: 13, color: KitColors.muted),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: KitText.sub,
        ),
      ),
    ],
  );
}

class const TenantFinancesRow({
  super.key,
  required final TenantFinances finances,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
    child: Row(
      children: [
        Expanded(
          child: _Figure(label: 'Total', value: finances.total.text),
        ),
        Expanded(
          child: _Figure(label: 'Soldé', value: finances.paid.text),
        ),
        Expanded(
          child: _Figure(
            label: 'Impayé',
            value: finances.unpaid.text,
            color: finances.unpaid.minor > 0 ? KitColors.error : KitColors.text,
          ),
        ),
      ],
    ),
  );
}

class const _Figure({
  required final String label,
  required final String value,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.text;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label : $value',
    excludeSemantics: true,
    child: Column(
      spacing: 3,
      children: [
        Text(label, style: KitText.tiny),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

abstract final class TenantTabs() {
  static const labels = [
    'Infos',
    'Baux',
    'Quittances',
    'Paiements',
    'Documents',
  ];
  static const infos = 0;
  static const leases = 1;
  static const receipts = 2;
  static const payments = 3;
  static const documents = 4;
}

String tenantDate(DateTime? date) =>
    date == null ? '—' : Formatters.dateLong(date);
