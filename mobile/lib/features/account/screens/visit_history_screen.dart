import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/visit_request.dart';
import '../viewmodels/visit_history_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/history/history_toolbar.dart';
import '../widgets/history/visit_card.dart';
import '../widgets/planche_session_gate.dart';

/// Maquette 51 : « Historique des visites ».
class const VisitHistoryScreen({super.key}) extends StatelessWidget {
  static const title = 'Historique des visites';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour voir vos demandes de visite.',
      builder: (context, _) => const _VisitHistoryView(),
    );
  }
}

class const _VisitHistoryView() extends StatefulWidget {
  @override
  State<_VisitHistoryView> createState() => _VisitHistoryViewState();
}

class _VisitHistoryViewState() extends State<_VisitHistoryView> {
  static const _filters = <VisitStatus?, String>{
    null: 'Toutes',
    VisitStatus.requested: 'En attente',
    VisitStatus.answered: 'Répondues',
  };

  final TextEditingController _search = TextEditingController();
  VisitStatus? _status;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<VisitHistoryViewModel>();
    final items = viewModel.filtered(_status, _query);
    return PlancheScaffold(
      title: VisitHistoryScreen.title,
      body: PlancheLoadBody<List<VisitRequest>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (all) => all.isEmpty,
        emptyBuilder: (_) => const _Empty(),
        builder: (context, all) => AccountScroll(
          onRefresh: viewModel.load,
          children: [
            HistoryToolbar<VisitStatus?>(
              controller: _search,
              placeholder: 'Rechercher une annonce, une agence…',
              searchLabel: 'Rechercher une visite',
              onQuery: (value) => setState(() => _query = value),
              selected: _status,
              onSelected: (value) => setState(() => _status = value),
              options: [
                for (final MapEntry(:key, :value) in _filters.entries)
                  PlancheStatusOption<VisitStatus?>(value: key, label: value),
              ],
            ),
            if (items.isEmpty)
              const _Empty()
            else
              PlancheList(
                children: [for (final visit in items) VisitCard(visit: visit)],
              ),
          ],
        ),
      ),
    );
  }
}

class const _Empty() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const PlancheEmpty(
      icon: PlancheIcons.eye,
      title: 'Aucune visite',
      message: 'Demandez une visite depuis le détail d’une annonce.',
    );
  }
}
