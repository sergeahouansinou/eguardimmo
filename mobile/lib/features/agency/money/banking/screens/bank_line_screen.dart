import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/state/load_state.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../org_ui/ag_badge.dart';
import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_dock.dart';
import '../../../org_ui/ag_empty.dart';
import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_page.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_search.dart';
import '../../../org_ui/ag_style.dart';
import '../../models/money_access.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import '../models/bank_match.dart';
import '../services/reconciliation_service.dart';
import '../viewmodels/book_lines_viewmodel.dart';
import '../viewmodels/lines_viewmodels.dart';
import '../widgets/bank_announce.dart';
import '../widgets/bank_candidate_card.dart';
import '../widgets/bank_candidates.dart';
import '../widgets/bank_line_actions_sheet.dart';
import '../widgets/bank_line_header.dart';
import '../widgets/bank_reason_sheet.dart';
import '../widgets/bank_tabs.dart';
import '../widgets/banking_common.dart';

/// Rapprochement d'un mouvement (planche 183) : suggestions ou écritures à
/// cocher, synthèse de l'écart, validation protégée par le serveur.
class const BankLineScreen({super.key}) extends StatefulWidget {
  @override
  State<BankLineScreen> createState() => _BankLineScreenState();
}

class _BankLineScreenState() extends State<BankLineScreen> {
  static const _lock = IconData(0xf6fe, fontFamily: 'AuthIcons');

  final _search = TextEditingController();
  BookLinesViewModel? _books;
  int? _booksVersion;
  int _tab = 0;
  String? _suggestionId;

  @override
  void dispose() {
    _search.dispose();
    _books?.dispose();
    super.dispose();
  }

  BookLinesViewModel _booksFor(BankLine line) {
    if (_books == null || _booksVersion != line.lockVersion) {
      _books?.dispose();
      _booksVersion = line.lockVersion;
      _books = BookLinesViewModel(
        context.read<ReconciliationService>(),
        context.read<BankLineViewModel>().organization,
        line,
        initialSameAmount: false,
      )..load();
    }
    return _books!;
  }

  void _pickSuggestion(BankSuggestion suggestion) {
    _books?.clearSelection();
    setState(
      () =>
          _suggestionId = _suggestionId == suggestion.id ? null : suggestion.id,
    );
  }

  void _pickBook(BookLinesViewModel books, BookLine entry) {
    _suggestionId = null;
    books.toggle(entry);
  }

  Future<void> _validate(LineDetail detail, BookLinesViewModel books) async {
    final vm = context.read<BankLineViewModel>();
    final suggestion = _selectedSuggestion(detail);
    final result = suggestion != null
        ? await vm.acceptSuggestion(suggestion)
        : await books.match();
    if (!mounted) return;
    if (announceWrite(context, result, 'Rapprochement validé')) {
      _suggestionId = null;
      books.clearSelection();
      await vm.load();
    }
  }

  BankSuggestion? _selectedSuggestion(LineDetail detail) {
    for (final suggestion in detail.suggestions) {
      if (suggestion.id == _suggestionId) return suggestion;
    }
    return null;
  }

  Future<void> _more(LineDetail detail) async {
    final choice = await showLineActionsSheet(context);
    if (choice == null || !mounted) return;
    final vm = context.read<BankLineViewModel>();
    if (choice.ignore case final reason?) {
      final result = await vm.ignore(detail.line, reason);
      if (mounted) {
        announceWrite(
          context,
          result,
          'Mouvement ignoré : ${reason.label.toLowerCase()}',
        );
      }
      return;
    }
    final confirmed = await showAgConfirm(
      context,
      title: 'Comptabiliser en frais bancaires ?',
      message: 'Une écriture de frais bancaires est créée pour ce mouvement.',
      confirmLabel: 'Comptabiliser',
      cancelLabel: 'Annuler',
    );
    if (!confirmed || !mounted) return;
    final result = await vm.bankCharges(detail.line);
    if (mounted) {
      announceWrite(context, result, 'Frais bancaires comptabilisés');
    }
  }

  Future<void> _undo(BankMatch match) async {
    final reason = await askUndoReason(context);
    if (reason == null || !mounted) return;
    final result = await context.read<BankLineViewModel>().undo(match, reason);
    if (mounted) announceWrite(context, result, 'Pointage annulé');
  }

  Future<void> _restore(BankLine line) async {
    final result = await context.read<BankLineViewModel>().restore(line);
    if (mounted) announceWrite(context, result, 'Mouvement restauré');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankLineViewModel>();
    final canWrite = canWriteDomain(context, MoneyDomain.banking);
    final detail = vm.state.dataOrNull;
    final books = detail == null ? null : _booksFor(detail.line);
    return AgPage(
      title: 'Rapprochement',
      dock: detail == null || books == null || !canWrite
          ? null
          : ListenableBuilder(
              listenable: books,
              builder: (context, _) => _dock(detail, books, vm.busy),
            ),
      children: [
        AsyncBody<LineDetail>(
          state: vm.state,
          onRetry: vm.load,
          builder: (context, detail) => ListenableBuilder(
            listenable: _booksFor(detail.line),
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: _content(detail, _booksFor(detail.line)),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _content(LineDetail detail, BookLinesViewModel books) {
    final line = detail.line;
    return [
      BankLineHeader(line: line, account: detail.account),
      switch (line.state) {
        LineState.unmatched => _candidates(detail, books),
        LineState.matched => _matched(detail),
        LineState.ignored => const SizedBox.shrink(),
      },
    ];
  }

  Widget _matched(LineDetail detail) {
    final match = detail.match;
    if (match == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const AgSection(title: 'Pointage'),
        AgCard(
          children: [
            AgKv(label: 'Type', value: match.kindLabel),
            for (final item in match.items)
              AgKv(
                label: item.isStatementLine
                    ? 'Ligne de relevé'
                    : 'Écriture comptable',
                value: item.amount.text,
              ),
          ],
        ),
      ],
    );
  }

  Widget _candidates(LineDetail detail, BookLinesViewModel books) {
    final suggestions = detail.suggestions;
    final onBooks = _tab == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        BankTabs(
          labels: ['Suggestions (${suggestions.length})', 'Écritures'],
          selected: _tab,
          onChanged: (index) => setState(() => _tab = index),
        ),
        if (onBooks)
          AgSearchField(
            controller: _search,
            placeholder: 'Quittance, paiement ou locataire…',
            semanticLabel: 'Rechercher une écriture',
            onChanged: (_) => setState(() {}),
          ),
        if (onBooks) ..._bookCards(books) else ..._suggestionCards(detail),
        _summary(detail, books),
        const AgNote(
          text: 'La validation est protégée par la double authentification.',
          icon: _lock,
        ),
      ],
    );
  }

  List<Widget> _suggestionCards(LineDetail detail) {
    if (detail.suggestions.isEmpty) {
      return const [
        AgEmpty(
          title: 'Aucune suggestion',
          message: 'Cherchez une écriture dans l’onglet Écritures.',
        ),
      ];
    }
    return [
      AgReg(
        padded: false,
        children: [
          for (final suggestion in detail.suggestions)
            BankCandidateCard(
              title: suggestion.action.label,
              amount: Money(
                suggestionMinor(suggestion, detail.line),
                detail.line.amount.currency,
              ).text,
              subtitle: suggestion.targets.length > 1
                  ? '${suggestion.targets.length} éléments à régler'
                  : 'Proposition du moteur de rapprochement',
              kind: suggestionKinds(suggestion),
              confidence: suggestion.confidence.shortLabel,
              confidenceTone: confidenceTone(suggestion.confidence),
              reasons: suggestion.explanations.join(' · '),
              selected: suggestion.id == _suggestionId,
              onToggle: () => _pickSuggestion(suggestion),
            ),
        ],
      ),
    ];
  }

  List<Widget> _bookCards(BookLinesViewModel books) {
    final data = books.state.dataOrNull;
    if (data == null) {
      return [
        switch (books.state) {
          Failed<BookLinesData>(:final message) => AgNote(
            text: message,
            icon: AgIcons.warning,
            color: AgC.error,
          ),
          _ => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
        if (books.state is Failed<BookLinesData>)
          AgTextButton(label: 'Réessayer', onPressed: books.load),
      ];
    }
    final shown = [
      for (final entry in data.items)
        if (bookLineMatches(entry, _search.text)) entry,
    ];
    if (shown.isEmpty) {
      return const [
        AgEmpty(
          title: 'Aucune écriture trouvée',
          message: 'Modifiez votre recherche.',
          icon: AgIcons.search,
        ),
      ];
    }
    return [
      AgReg(
        padded: false,
        children: [
          for (final entry in shown)
            BankCandidateCard(
              title: entry.entryLabel,
              amount: entry.amount.text,
              subtitle: bookLineSubtitle(entry),
              kind: entry.relation ?? 'Écriture',
              selected: books.selected.contains(entry.lineId),
              onToggle: () => _pickBook(books, entry),
            ),
        ],
      ),
      if (data.nextCursor != null)
        AgTextButton(
          label: books.loadingMore ? 'Chargement…' : 'Afficher plus',
          expanded: true,
          onPressed: books.loadingMore ? null : books.loadMore,
        ),
    ];
  }

  ({int count, int minor, bool balanced}) _selection(
    LineDetail detail,
    BookLinesViewModel books,
  ) {
    final line = detail.line;
    final target = line.amount.minor.abs();
    final suggestion = _selectedSuggestion(detail);
    if (suggestion != null) {
      final minor = suggestionMinor(suggestion, line);
      return (count: 1, minor: minor, balanced: minor == target);
    }
    final entries = books.state.dataOrNull?.items ?? const <BookLine>[];
    var minor = 0;
    for (final entry in entries) {
      if (books.selected.contains(entry.lineId)) {
        minor += entry.amount.minor.abs();
      }
    }
    return (
      count: books.selected.length,
      minor: minor,
      balanced: books.selected.isNotEmpty && minor == target,
    );
  }

  Widget _summary(LineDetail detail, BookLinesViewModel books) {
    final currency = detail.line.amount.currency;
    final selection = _selection(detail, books);
    final gap = (detail.line.amount.minor.abs() - selection.minor).abs();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: agFrame(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          AgKv(
            label: 'Sélection (${selection.count})',
            value: Money(selection.minor, currency).text,
            ruled: false,
          ),
          AgKv(
            label: 'Montant du mouvement',
            value: Money(detail.line.amount.minor.abs(), currency).text,
            ruled: false,
          ),
          const AgRule(),
          Row(
            spacing: 8,
            children: [
              const Text('Écart', style: AgText.title),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AgBadgeSlot(
                    badge: AgBadge(
                      label: selection.balanced
                          ? 'Équilibré'
                          : Money(gap, currency).text,
                      tone: selection.balanced ? AgTone.ok : AgTone.warn,
                    ),
                    maxWidth: double.infinity,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dock(LineDetail detail, BookLinesViewModel books, bool busy) {
    final line = detail.line;
    final match = detail.match;
    switch (line.state) {
      case LineState.unmatched:
        final selection = _selection(detail, books);
        return AgDock(
          primary: AgButton(
            label: 'Valider le rapprochement',
            icon: AgIcons.toastCheck,
            busy: busy,
            onPressed: selection.balanced && !busy
                ? () => _validate(detail, books)
                : null,
          ),
          leading: [
            AgTextButton(
              label: 'Autres actions',
              onPressed: () => _more(detail),
            ),
          ],
        );
      case LineState.matched:
        return AgDock(
          primary: const AgButton(
            label: 'Rapprochement validé',
            onPressed: null,
          ),
          trailing: [
            if (match != null && !match.isUndone)
              AgTextButton(
                label: 'Annuler le pointage',
                danger: true,
                onPressed: () => _undo(match),
              ),
          ],
        );
      case LineState.ignored:
        return AgDock(
          primary: AgButton(
            label: 'Restaurer le mouvement',
            busy: busy,
            onPressed: busy ? null : () => _restore(line),
          ),
        );
    }
  }
}
