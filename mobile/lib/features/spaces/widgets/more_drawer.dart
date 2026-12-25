import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/app_tab.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../profiles/models/app_profile.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../sebook/widgets/home/home_sheet.dart';
import 'space_style.dart';
import 'space_top_bar.dart';

const _appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '0.1.0',
);

class const _Entry({
  required final String label,
  required final String route,
  required final IconData icon,
  required final IconData activeIcon,
  final AppTab? tab,
}) {}

class const _Section({
  required final String id,
  required final String label,
  required final ProfileKind? kind,
  required final List<_Entry> entries,
}) {}

const _sections = [
  _Section(
    id: 'locataire',
    label: 'Espace locataire',
    kind: ProfileKind.tenant,
    entries: [
      _Entry(
        label: 'Mes biens',
        route: RouteName.tenantHome,
        icon: IconData(0xf447, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf6ca, fontFamily: 'AuthIcons'),
        tab: AppTab.tenantHome,
      ),
      _Entry(
        label: 'Mes quittances',
        route: RouteName.tenantRent,
        icon: IconData(0xf638, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf639, fontFamily: 'AuthIcons'),
        tab: AppTab.tenantRent,
      ),
      _Entry(
        label: 'Signaler un incident',
        route: RouteName.tenantRequests,
        icon: IconData(0xf8a0, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf8a1, fontFamily: 'AuthIcons'),
        tab: AppTab.tenantRequests,
      ),
      _Entry(
        label: 'Mes documents',
        route: RouteName.tenantDocuments,
        icon: IconData(0xf434, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf435, fontFamily: 'AuthIcons'),
        tab: AppTab.tenantDocuments,
      ),
      _Entry(
        label: 'Messages',
        route: RouteName.messages,
        icon: Icons.chat_bubble_outline_rounded,
        activeIcon: Icons.chat_bubble_rounded,
      ),
    ],
  ),
  _Section(
    id: 'proprietaire',
    label: 'Espace propriétaire',
    kind: ProfileKind.owner,
    entries: [
      _Entry(
        label: 'Tableau de bord',
        route: RouteName.ownerHome,
        icon: IconData(0xf5c5, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf5c6, fontFamily: 'AuthIcons'),
        tab: AppTab.ownerHome,
      ),
      _Entry(
        label: 'Mes biens',
        route: RouteName.ownerProperties,
        icon: IconData(0xf8b5, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf8b5, fontFamily: 'AuthIcons'),
        tab: AppTab.ownerProperties,
      ),
      _Entry(
        label: 'Relevés',
        route: RouteName.ownerStatement,
        icon: IconData(0xf8d0, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf8d1, fontFamily: 'AuthIcons'),
        tab: AppTab.ownerStatement,
      ),
      _Entry(
        label: 'Virements',
        route: RouteName.ownerPayouts,
        icon: IconData(0xf516, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf516, fontFamily: 'AuthIcons'),
        tab: AppTab.ownerPayouts,
      ),
      _Entry(
        label: 'Documents',
        route: RouteName.ownerDocuments,
        icon: IconData(0xf434, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf435, fontFamily: 'AuthIcons'),
        tab: AppTab.ownerDocuments,
      ),
      _Entry(
        label: 'Fiscalité',
        route: RouteName.ownerTax,
        icon: IconData(0xf73f, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf73f, fontFamily: 'AuthIcons'),
        tab: AppTab.ownerTax,
      ),
    ],
  ),
  _Section(
    id: 'agence',
    label: 'Espace professionnel',
    kind: ProfileKind.agency,
    entries: [
      _Entry(
        label: 'Tableau de bord',
        route: RouteName.agencyHome,
        icon: IconData(0xf5c5, fontFamily: 'AuthIcons'),
        activeIcon: IconData(0xf5c6, fontFamily: 'AuthIcons'),
        tab: AppTab.agencyHome,
      ),
    ],
  ),
];

/// Menu « Plus » des barres d'onglets : compte, accueil public et un accordéon
/// par espace dont le profil est disponible.
Future<void> showMoreDrawer(BuildContext context, {AppTab? current}) {
  final navigator = Navigator.of(context);
  return showHomeSheet<void>(
    context,
    maxHeightFactor: .88,
    builder: (sheetContext) => _Drawer(
      current: current,
      onGo: (route) {
        Navigator.of(sheetContext).pop();
        RouterManager.go(navigator, route);
      },
    ),
  );
}

class const _Drawer({
  required final AppTab? current,
  required final ValueChanged<String> onGo,
}) extends StatefulWidget {
  @override
  State<_Drawer> createState() => _DrawerState();
}

class _DrawerState() extends State<_Drawer> {
  late String? _open = _sectionOf(widget.current);

  static String? _sectionOf(AppTab? tab) {
    if (tab == null) return null;
    for (final section in _sections) {
      if (section.entries.any((e) => e.tab == tab)) return section.id;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionViewModel>().user;
    final kinds = {
      for (final profile in context.watch<ProfilesViewModel>().profiles)
        profile.kind,
    };
    final sections = [
      for (final section in _sections)
        if (kinds.contains(section.kind) || _open == section.id) section,
    ];
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          _Header(name: user?.name ?? '', email: user?.email ?? ''),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text(
                    'Navigation',
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w500,
                      color: HomeColors.muted,
                    ),
                  ),
                ),
                _Item(
                  label: 'Accueil',
                  icon: SpIcons.home,
                  activeIcon: SpIcons.homeFill,
                  active: false,
                  onTap: () => widget.onGo(RouteName.explore),
                ),
                for (final section in sections) ...[
                  _SectionHead(
                    label: section.label,
                    open: _open == section.id,
                    onTap: () => setState(
                      () => _open = _open == section.id ? null : section.id,
                    ),
                  ),
                  if (_open == section.id)
                    for (final entry in section.entries)
                      _Item(
                        label: entry.label,
                        icon: entry.icon,
                        activeIcon: entry.activeIcon,
                        active:
                            entry.tab != null && entry.tab == widget.current,
                        onTap: () => widget.onGo(entry.route),
                      ),
                ],
              ],
            ),
          ),
          const _Footer(),
        ],
      ),
    );
  }
}

class const _Header({required final String name, required final String email})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: EgBrightness.pick(
              const Color(0xFFDDE4E5),
              EgTokens.darkBorderDefault,
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HomeColors.accentTint,
              ),
              child: Text(
                initialsOf(name),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.accentDark,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SpText.strong,
                  ),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SpText.support,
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

class const _SectionHead({
  required final String label,
  required final bool open,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: open,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      height: 16 / 13,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.text,
                    ),
                  ),
                ),
                Icon(
                  open ? SpIcons.chevronDown : SpIcons.chevron,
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

class const _Item({
  required final String label,
  required final IconData icon,
  required final IconData activeIcon,
  required final bool active,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 44,
          color: active ? HomeColors.surface : null,
          child: Stack(
            children: [
              if (active)
                Positioned(
                  left: 0,
                  top: 13,
                  child: Container(
                    width: 3,
                    height: 18,
                    decoration: BoxDecoration(
                      color: HomeColors.accentFill,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  spacing: 14,
                  children: [
                    SizedBox(
                      width: 20,
                      child: Icon(
                        active ? activeIcon : icon,
                        size: 18,
                        color: active ? HomeColors.accent : HomeColors.muted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: active ? HomeColors.text : HomeColors.text2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Footer() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: EgBrightness.pick(
              const Color(0xFFDDE4E5),
              EgTokens.darkBorderDefault,
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'v$_appVersion',
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w500,
                color: HomeColors.muted,
              ),
            ),
            Text(
              'eGuardImmo',
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w500,
                color: HomeColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
