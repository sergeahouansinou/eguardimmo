import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/state/load_state.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/state_message.dart';
import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_empty.dart';
import '../../../org_ui/ag_page.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_search.dart';
import '../../../org_ui/ag_style.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../banking_route_names.dart';
import '../models/bank_account.dart';
import '../models/bank_line.dart';
import '../models/line_filter.dart';
import '../viewmodels/accounts_viewmodels.dart';
import '../viewmodels/draft_reconciliation_viewmodel.dart';
import '../viewmodels/lines_viewmodels.dart';
import '../widgets/bank_account_card.dart';
import '../widgets/bank_format.dart';
import '../widgets/bank_more_sheet.dart';
import '../widgets/bank_movement_row.dart';
import '../widgets/bank_summary.dart';
import '../widgets/banking_common.dart';
import '../widgets/line_filter_sheet.dart';

/// Écran « Banque » (planche 182) : comptes, compteurs, rapprochement en
/// cours et mouvements. Sert aussi la liste des mouvements d'un relevé.
class const BankAccountsScreen({super.key}) extends StatefulWidget {
  @override
  State<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState() extends State<BankAccountsScreen> {
  static const _tabs = [
    LineTab.all,
    LineTab.toMatch,
    LineTab.matched,
    LineTab.ignored,
  ];
  static const _statusLabels = ['Tous', 'À pointer', 'Pointés', 'Ignorés'];

  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() => Future.wait([
    context.read<BankAccountsViewModel>().load(),
    context.read<BankLinesViewModel>().load(),
    context.read<DraftReconciliationViewModel>().load(),
  ]);

  Future<void> _open(String route, [Object? arguments]) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) await _reload();
  }

  Future<void> _toggleAccount(String id) async {
    final accounts = context.read<BankAccountsViewModel>();
    final lines = context.read<BankLinesViewModel>();
    final next = accounts.selectedId == id ? null : id;
    await Future.wait([
      accounts.select(next),
      lines.apply(lines.filter.copyWith(accountId: () => next)),
    ]);
  }

  Future<void> _filters() async {
    final lines = context.read<BankLinesViewModel>();
    final next = await showLineFilterSheet(
      context,
      filter: lines.filter,
      now: context.read<AppClock>().now(),
    );
    if (next != null) await lines.apply(next);
  }

  Future<void> _more() async {
    final accounts = context.read<BankAccountsViewModel>();
    final lines = context.read<BankLinesViewModel>();
    final choice = await showBankMoreSheet(
      context,
      canWrite: canWriteDomain(context, MoneyDomain.banking, listen: false),
      accounts: accounts.state.dataOrNull?.accounts ?? const [],
      safeSuggestions: lines.preselected.length,
    );
    if (choice == null || !mounted) return;
    switch (choice.action) {
      case BankMenuAction.acceptSuggestions:
        final result = await lines.acceptPreselected();
        if (mounted) announce(context, result, 'Suggestions acceptées.');
        if (mounted) await _reload();
      case BankMenuAction.addAccount:
        await _open(
          BankingRoutes.accountForm,
          const AccountFormArgs(AccountFormMode.create),
        );
      case BankMenuAction.statements:
        await _open(BankingRoutes.statements);
      case BankMenuAction.reconciliations:
        await _open(MoneyRoutes.reconciliations);
      case BankMenuAction.rules:
        await _open(BankingRoutes.rules);
      case BankMenuAction.account:
        if (choice.accountId case final id?) {
          await _open(BankingRoutes.account, ResourceArgs(id));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<BankAccountsViewModel>();
    final lines = context.watch<BankLinesViewModel>();
    final draft = context.watch<DraftReconciliationViewModel>();
    // Provider crée les droits à la demande : l'observer ici lance leur chargement.
    context.watch<MoneyAccessViewModel>();
    final home = accounts.state.dataOrNull;
    return AgPage(
      title: 'Banque',
      root: true,
      actions: [
        AgIconButton(
          icon: AgIcons.more,
          label: 'Plus d’actions',
          onPressed: _more,
        ),
      ],
      children: home == null
          ? [_gate(accounts)]
          : [..._content(home, accounts, lines, draft)],
    );
  }

  Widget _gate(BankAccountsViewModel accounts) => SizedBox(
    height: 420,
    child: switch (accounts.state) {
      Failed<BankingHome>(:final message) => StateMessage(
        message: message,
        actionLabel: 'Réessayer',
        onAction: _reload,
      ),
      _ => const Skeleton(kind: SkeletonKind.list),
    },
  );

  List<Widget> _content(
    BankingHome home,
    BankAccountsViewModel accounts,
    BankLinesViewModel lines,
    DraftReconciliationViewModel draft,
  ) {
    final counts = home.overview.counts;
    final filter = lines.filter;
    final tab = _tabs.indexOf(filter.tab).clamp(0, _tabs.length - 1);
    final selectedId = accounts.selectedId;
    return [
      AgSection(
        title: 'Comptes bancaires',
        trailing: home.accounts.isEmpty
            ? null
            : Text(
                selectedId == null ? 'Touchez pour filtrer' : 'Filtre actif',
                style: AgText.tiny,
              ),
      ),
      if (home.accounts.isEmpty)
        const AgEmpty(
          title: 'Aucun compte bancaire',
          message: 'Ajoutez un compte pour suivre ses mouvements.',
        )
      else
        AgReg(
          padded: false,
          children: [
            for (final account in home.accounts)
              BankAccountCard(
                account: account,
                overview: home.balances[account.id],
                selected: account.id == selectedId,
                onTap: () => _toggleAccount(account.id),
              ),
          ],
        ),
      BankKpis(toMatch: counts.unmatched, suggestions: counts.suggested),
      ReconciliationBanner(
        draft: draft.state.dataOrNull,
        onTap: () => switch (draft.state.dataOrNull) {
          final item? => _open(
            BankingRoutes.reconciliation,
            ResourceArgs(item.id),
          ),
          null => _open(MoneyRoutes.reconciliations),
        },
      ),
      ..._movements(home, lines, tab, [
        counts.unmatched + counts.matched + counts.ignored,
        counts.unmatched,
        counts.matched,
        counts.ignored,
      ]),
    ];
  }

  List<Widget> _movements(
    BankingHome home,
    BankLinesViewModel lines,
    int tab,
    List<int> counts,
  ) {
    final data = lines.state.dataOrNull;
    final shown = data == null
        ? const <BankLine>[]
        : [
            for (final line in data.lines)
              if (movementMatches(line, _search.text)) line,
          ];
    return [
      AgSection(
        title: 'Mouvements',
        trailing: AgStatusSelect(
          labels: _statusLabels,
          counts: counts,
          selected: tab,
          semanticLabel: 'Filtrer par statut',
          onSelected: (index) =>
              lines.apply(lines.filter.copyWith(tab: _tabs[index])),
        ),
      ),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: AgSearchField(
              controller: _search,
              placeholder: 'Libellé, tiers ou montant…',
              semanticLabel: 'Rechercher un mouvement',
              onChanged: (_) => setState(() {}),
            ),
          ),
          _FilterButton(
            active: lines.filter.activeCount > 0,
            onPressed: _filters,
          ),
        ],
      ),
      if (data != null)
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${shown.length} ligne${shown.length > 1 ? 's' : ''}',
            style: AgText.tiny,
          ),
        ),
      if (data == null)
        SizedBox(
          height: 240,
          child: switch (lines.state) {
            Failed<LinesData>(:final message) => StateMessage(
              message: message,
              actionLabel: 'Réessayer',
              onAction: lines.load,
            ),
            _ => const Skeleton(kind: SkeletonKind.list),
          },
        )
      else if (shown.isEmpty)
        const AgEmpty(
          title: 'Aucun mouvement',
          message: 'Modifiez votre recherche ou vos filtres.',
          icon: IconData(0xf8b5, fontFamily: 'AuthIcons'),
        )
      else
        AgReg(
          padded: false,
          children: [
            for (final line in shown)
              BankMovementRow(
                line: line,
                accountName: _accountName(home.accounts, line),
                onTap: () => _open(BankingRoutes.line, ResourceArgs(line.id)),
              ),
          ],
        ),
    ];
  }

  String _accountName(List<BankAccount> accounts, BankLine line) {
    for (final account in accounts) {
      if (account.id == line.accountId) {
        return ledgerShortName(account.ledgerRole);
      }
    }
    return 'Compte';
  }
}

class const _FilterButton({
  required final bool active,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: active ? 'Filtres actifs' : 'Filtres',
      child: Semantics(
        button: true,
        label: active ? 'Filtres actifs' : 'Filtres',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AgC.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: active ? AgC.accent : AgC.box),
            ),
            child: Icon(AgIcons.filter, size: 20, color: AgC.ok),
          ),
        ),
      ),
    );
  }
}
