import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/routes/router_manager.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/load_state.dart';
import '../../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../profiles/models/app_profile.dart';
import '../../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_empty.dart';
import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_search.dart';
import '../../../org_ui/ag_style.dart';
import '../../../team/widgets/team_root_page.dart';
import '../../models/agency_entry.dart';
import '../viewmodels/agencies_viewmodel.dart';
import '../widgets/ag_state_block.dart';
import '../widgets/agency_tile.dart';

const _filters = ['Toutes', 'Visibles', 'Masquées'];

/// Planche 162 : les agences de la personne, l'agence active, la création.
class const AgenciesScreen({super.key}) extends StatefulWidget {
  @override
  State<AgenciesScreen> createState() => _AgenciesScreenState();
}

class _AgenciesScreenState() extends State<AgenciesScreen> {
  final _search = TextEditingController();
  int _filter = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AgencyEntry> _shown(List<AgencyEntry> all, Set<String>? wanted) {
    final query = _search.text.trim().toLowerCase();
    return [
      for (final agency in all)
        if ((wanted == null || wanted.contains(agency.id)) &&
            (query.isEmpty || agency.name.toLowerCase().contains(query)))
          agency,
    ];
  }

  void _select(int index) {
    setState(() => _filter = index);
    if (index != 0) context.read<AgenciesViewModel>().loadListings();
  }

  Future<void> _open(String route, {Object? arguments}) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (!mounted) return;
    final viewModel = context.read<AgenciesViewModel>();
    await viewModel.load();
    if (mounted && _filter != 0) await viewModel.loadListings();
  }

  Future<void> _activate(AgencyEntry agency) async {
    final profiles = context.read<ProfilesViewModel>();
    final navigator = Navigator.of(context);
    if (profiles.active.organization == agency.id) {
      agToast(context, 'Cette agence est déjà active');
      return;
    }
    final confirmed = await showAgConfirm(
      context,
      title: 'Confirmation',
      message: 'Voulez-vous rendre active l’agence « ${agency.name} » ?',
      confirmLabel: 'Oui, activer',
    );
    if (!confirmed || !mounted) return;
    final profile = profiles.profiles
        .where((profile) => profile.organization == agency.id)
        .firstOrNull;
    if (profile == null) {
      agToast(
        context,
        'Cette agence est introuvable dans vos profils. Actualisez la liste.',
        warning: true,
      );
      return;
    }
    profiles.select(profile);
    agToast(context, 'Agence active : ${agency.name}');
    if (profile.kind != ProfileKind.agency) {
      RouterManager.go(navigator, RouteName.ownerHome);
    }
  }

  Future<void> _askVisibility(AgencyEntry agency) async {
    final viewModel = context.read<AgenciesViewModel>();
    try {
      final current = await viewModel.listing(agency.id);
      if (!mounted) return;
      final confirmed = await showAgConfirm(
        context,
        title: 'Confirmation',
        message: current.listed
            ? 'Voulez-vous masquer cette agence ? Elle ne sera plus visible publiquement.'
            : 'Voulez-vous rendre cette agence visible publiquement ?',
        confirmLabel: current.listed ? 'Masquer' : 'Rendre visible',
        danger: current.listed,
      );
      if (!confirmed || !mounted) return;
      await viewModel.saveListing(
        agency.id,
        current.withListed(!current.listed),
      );
      if (!mounted) return;
      agToast(
        context,
        current.listed
            ? '${agency.name} n’est plus visible publiquement'
            : '${agency.name} est visible publiquement',
      );
      if (_filter != 0) await viewModel.loadListings();
    } on ApiException catch (error) {
      if (mounted) agToast(context, error.message, warning: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgenciesViewModel>();
    final activeId = context.watch<ProfilesViewModel>().active.organization;
    final all = viewModel.state.dataOrNull;
    final listed = viewModel.listed.dataOrNull;
    final wanted = switch (_filter) {
      0 => null,
      1 => listed,
      _ => viewModel.hidden,
    };
    final waiting = _filter != 0 && listed == null;
    final shown = all == null ? const <AgencyEntry>[] : _shown(all, wanted);
    return TeamRootPage(
      title: 'Mes agences',
      titleTrailing: AgStatusSelect(
        labels: _filters,
        selected: _filter,
        onSelected: _select,
        semanticLabel: 'Filtrer par statut',
      ),
      actions: [
        AgIconButton(
          icon: AgIcons.plus,
          label: 'Nouvelle agence',
          onPressed: () => _open(RouteName.agencyAgencyNew),
        ),
      ],
      tabs: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AgLayout.gutter),
        child: AgSearchField(
          controller: _search,
          placeholder: 'Rechercher une agence…',
          semanticLabel: 'Rechercher une agence',
          onChanged: (_) => setState(() {}),
        ),
      ),
      onRefresh: viewModel.load,
      children: [
        if (all == null)
          AgStateBlock<List<AgencyEntry>>(
            state: viewModel.state,
            onRetry: viewModel.load,
          )
        else ...[
          if (viewModel.state case Failed<List<AgencyEntry>>(:final message))
            RefreshFailureBanner(
              message: message,
              onRetry: viewModel.load,
              padding: EdgeInsets.zero,
            ),
          if (waiting)
            AgStateBlock<Set<String>>(
              state: viewModel.listed,
              onRetry: viewModel.loadListings,
            )
          else if (shown.isEmpty)
            const AgEmpty(
              title: 'Aucune agence trouvée',
              message: 'Modifiez votre recherche ou le filtre de visibilité.',
            )
          else
            AgReg(
              padded: false,
              children: [
                for (final agency in shown)
                  AgencyTile(
                    key: ValueKey(agency.id),
                    agency: agency,
                    active: agency.id == activeId,
                    onActivate: () => _activate(agency),
                    onEdit: () => _open(
                      RouteName.agencyAgencyEdit,
                      arguments: ResourceArgs(agency.id),
                    ),
                    onVisibility: () => _askVisibility(agency),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}
