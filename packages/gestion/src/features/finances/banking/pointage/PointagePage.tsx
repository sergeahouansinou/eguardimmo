'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Alert, Button, DateRangeField, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, TextField } from '@eguardimmo/ui';
import { Banknote, CalendarDays, Landmark, RefreshCw, SlidersHorizontal, Sparkles, Upload } from 'lucide-react';
import { useEffect, useState } from 'react';
import type { ReactNode } from 'react';
import { NoRows, useGestionNavigation } from '../../../locataires/kit';
import { formatDateFr } from '../../../locataires/kit/dates';
import { useCursorPages } from '../../rent/CursorPager';
import { IgnoreDialog } from '../IgnoreDialog';
import { AcceptDialog, AcceptSummary, RestoreDialog, UndoDialog } from '../LineDialogs';
import { isAcceptable } from '../LinesTable';
import type { LineAction } from '../LinesTable';
import { MatchDialog } from '../MatchDialog';
import { SettleDialog } from '../SettleDialog';
import { useAccounts, useBankingPermissions, useLines, useOverview, useRefreshBanking } from '../hooks';
import type { AcceptResult, BankAccount, BankLine } from '../model';
import { BankingGate } from '../parts/BankingGate';
import { QueryState } from '../parts/states';
import { bankingPaths } from '../paths';
import { pointageQuery, readPointageFilters } from './filters';
import type { PointageFilters } from './filters';
import { PointageKpis } from './PointageKpis';
import { PointageRow } from './PointageRow';

const POLL_MS = 5000;
const POLL_WINDOW_MS = 90_000;
const MAX_ACCEPT = 50;
const SEARCH_DELAY_MS = 250;
const DIRECTION_OPTIONS = [
  { value: 'credit', label: 'Encaissements' },
  { value: 'debit', label: 'Décaissements' },
];

export function PointagePage() {
  return (
    <BankingGate>
      <Content />
    </BankingGate>
  );
}

function Content() {
  const accounts = useAccounts();
  if (accounts.data === undefined) return <QueryState query={accounts} label="Chargement des comptes" title="Impossible de charger les comptes" />;
  return <Workspace accounts={accounts.data} />;
}

function useDelayed(value: string): string {
  const [delayed, setDelayed] = useState(value);
  useEffect(() => {
    const timer = setTimeout(() => { setDelayed(value); }, SEARCH_DELAY_MS);
    return () => { clearTimeout(timer); };
  }, [value]);
  return delayed;
}

function periodText(from: string, to: string): string {
  if (from !== '' && to !== '') return `${formatDateFr(from)} – ${formatDateFr(to)}`;
  if (from !== '') return `depuis le ${formatDateFr(from)}`;
  return to === '' ? '' : `jusqu’au ${formatDateFr(to)}`;
}

function Header({ children }: { children?: ReactNode }) {
  const { Link } = useGestionNavigation();
  return (
    <PageHeader
      Link={Link}
      breadcrumb={[{ label: 'Comptabilité' }, { label: 'Banque et rapprochement' }]}
      title="Banque et rapprochement"
      subtitle="Rapprochez le relevé bancaire des écritures. Les montants identiques sont proposés d’office, vous n’avez qu’à valider."
      actions={
        <>
          <Button variant="secondary" asChild>
            <Link href={bankingPaths.import}>
              <Icon icon={Upload} />
              Importer un relevé
            </Link>
          </Button>
          <Button variant="secondary" asChild>
            <Link href={bankingPaths.statements}>Relevés</Link>
          </Button>
          <Button variant="secondary" asChild>
            <Link href={bankingPaths.accounts}>
              <Icon icon={Landmark} />
              Comptes bancaires
            </Link>
          </Button>
          {children}
        </>
      }
    />
  );
}

function Workspace({ accounts }: { accounts: readonly BankAccount[] }) {
  const { search, push } = useGestionNavigation();
  const permissions = useBankingPermissions();
  const refresh = useRefreshBanking();
  const pages = useCursorPages();
  const wanted = search.get('compte');
  const fallback = accounts.find((account) => account.id === wanted)?.id ?? accounts.find((account) => account.status === 'active')?.id ?? accounts[0]?.id ?? '';
  const [filters, setFilters] = useState<PointageFilters>(() => readPointageFilters({ account: fallback }));
  const [perPage, setPerPage] = useState(25);
  const [polling, setPolling] = useState(search.get('calcul') === '1');
  const [selected, setSelected] = useState<readonly string[]>([]);
  const [accepting, setAccepting] = useState<readonly BankLine[] | null>(null);
  const [dialog, setDialog] = useState<{ action: Exclude<LineAction, 'accept'>; line: BankLine } | null>(null);
  const [summary, setSummary] = useState<AcceptResult | null>(null);
  const account = accounts.find((item) => item.id === filters.account);
  const writable = permissions.available && account?.status === 'active';
  const term = useDelayed(filters.q);

  useEffect(() => {
    if (!polling) return undefined;
    const timer = setTimeout(() => { setPolling(false); }, POLL_WINDOW_MS);
    return () => { clearTimeout(timer); };
  }, [polling]);

  const lines = useLines(pointageQuery(filters, { currency: account?.currency, search: term, cursor: pages.cursor, perPage }), {
    enabled: filters.account !== '',
    pollMs: polling && filters.state === 'unmatched' ? POLL_MS : false,
  });
  const overview = useOverview(filters.account);
  const items = lines.data?.items ?? [];
  const total = lines.data?.total;
  const waiting = filters.state === 'unmatched' && items.some((line) => line.suggestion === null);

  const patch = (changes: Partial<PointageFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    pages.reset();
    setSelected([]);
  };
  const toggle = (lineId: string) => {
    setSelected((current) => (current.includes(lineId) ? current.filter((id) => id !== lineId) : current.length >= MAX_ACCEPT ? current : [...current, lineId]));
  };
  const onAction = (action: LineAction, line: BankLine) => {
    if (action === 'accept') setAccepting([line]);
    else setDialog({ action, line });
  };
  const dialogLine = (action: Exclude<LineAction, 'accept'>): BankLine | null => (dialog?.action === action ? dialog.line : null);
  const closeDialog = () => { setDialog(null); };
  const chosen = items.filter((line) => selected.includes(line.id) && isAcceptable(line));
  const automatic = items.filter(isAcceptable).slice(0, MAX_ACCEPT);

  if (accounts.length === 0) {
    return (
      <>
        <Header />
        <NoRows>Aucun compte suivi. Ajoutez un compte bancaire puis importez un relevé.</NoRows>
      </>
    );
  }

  const period = periodText(filters.from, filters.to);
  const amounts = [filters.amountMin, filters.amountMax].filter((value) => value !== '').length;
  const more = [filters.direction !== '', filters.suggested].filter(Boolean).length;
  const accountName = account ? `${account.label} · ••••${account.last4}` : '';
  const directionName = DIRECTION_OPTIONS.find((option) => option.value === filters.direction)?.label;
  const tokens = [
    ...(period === '' ? [] : [{ id: 'period', label: 'Période', value: period, onRemove: () => { patch({ from: '', to: '' }); } }]),
    ...(filters.amountMin === '' ? [] : [{ id: 'min', label: 'Montant minimum', value: filters.amountMin, onRemove: () => { patch({ amountMin: '' }); } }]),
    ...(filters.amountMax === '' ? [] : [{ id: 'max', label: 'Montant maximum', value: filters.amountMax, onRemove: () => { patch({ amountMax: '' }); } }]),
    ...(directionName === undefined ? [] : [{ id: 'direction', label: 'Sens', value: directionName, onRemove: () => { patch({ direction: '' }); } }]),
    ...(filters.suggested ? [{ id: 'suggested', label: 'Suggestion', value: 'avec proposition', onRemove: () => { patch({ suggested: false }); } }] : []),
  ];
  const counts = overview.data?.counts;
  const before = (pages.page - 1) * perPage;
  const footer = total === undefined ? `${String(items.length)} lignes affichées` : `Affichage de ${String(items.length === 0 ? 0 : before + 1)} à ${String(before + items.length)} sur ${String(total)}`;

  return (
    <>
      <Header>
        {writable && filters.state === 'unmatched' ? (
          <Button disabled={automatic.length === 0} onClick={() => { setAccepting(automatic); }}>
            <Icon icon={Sparkles} />
            Rapprocher automatiquement
          </Button>
        ) : null}
      </Header>
      <PointageKpis accountId={filters.account} unmatchedSelected={filters.state === 'unmatched'} onUnmatched={() => { patch({ state: 'unmatched' }); }} />
      <ListCard aria-label="Lignes du relevé">
        <ListTabs
          label="État des lignes"
          value={filters.state}
          onValueChange={(next) => {
            if (next === 'reconciliations') push(bankingPaths.reconciliations);
            else patch({ state: readPointageFilters({ state: next }).state });
          }}
          tabs={[
            { value: 'unmatched', label: 'À rapprocher', count: counts?.unmatched },
            { value: 'matched', label: 'Rapprochées', count: counts?.matched },
            { value: 'ignored', label: 'Ignorées', count: counts?.ignored },
            { value: 'reconciliations', label: 'États de rapprochement', count: counts?.reconciliations },
          ]}
          end={<SavedViews screen="banque" filters={filters} onApply={(saved) => { const next = readPointageFilters(saved); patch({ ...next, account: accounts.some((item) => item.id === next.account) ? next.account : fallback }); }} />}
        >
          <FilterBar summary={`${String(items.length)} ${items.length > 1 ? 'lignes affichées' : 'ligne affichée'}`}>
            <ListSearch label="Rechercher une ligne du relevé" placeholder="Libellé, montant…" value={filters.q} onChange={(q) => { patch({ q }); }} />
            <FilterButton label="Compte" icon={Landmark} value={accountName}>
              <FilterOptions label="Compte" options={accounts.map((item) => ({ value: item.id, label: `${item.label} · ••••${item.last4}` }))} selected={[filters.account]} onChange={(next) => { const value = next.at(-1); if (value !== undefined) patch({ account: value }); }} single />
            </FilterButton>
            <FilterButton label="Période" icon={CalendarDays} {...(period === '' ? {} : { value: period, onClear: () => { patch({ from: '', to: '' }); } })}>
              <DateRangeField legend="Période" from={filters.from} to={filters.to} onFromChange={(from) => { patch({ from }); }} onToChange={(to) => { patch({ to }); }} />
            </FilterButton>
            <FilterButton label="Montant" icon={Banknote} {...(amounts === 0 ? {} : { count: amounts, onClear: () => { patch({ amountMin: '', amountMax: '' }); } })}>
              <TextField label="Montant minimum" placeholder="0,00" inputMode="decimal" value={filters.amountMin} onChange={(event) => { patch({ amountMin: event.target.value }); }} />
              <TextField label="Montant maximum" placeholder="1 000,00" inputMode="decimal" value={filters.amountMax} onChange={(event) => { patch({ amountMax: event.target.value }); }} />
            </FilterButton>
            <FilterButton label="Plus de filtres" icon={SlidersHorizontal} {...(more === 0 ? {} : { count: more, onClear: () => { patch({ direction: '', suggested: false }); } })}>
              <FilterOptions label="Sens" options={DIRECTION_OPTIONS} selected={filters.direction === '' ? [] : [filters.direction]} onChange={(next) => { patch({ direction: readPointageFilters({ direction: next.at(-1) ?? '' }).direction }); }} single />
              <FilterOptions label="Proposition" options={[{ value: '1', label: 'Avec proposition seulement' }]} selected={filters.suggested ? ['1'] : []} onChange={(next) => { patch({ suggested: next.length > 0 }); }} />
            </FilterButton>
          </FilterBar>
          <FilterTokens tokens={tokens} onClearAll={() => { patch({ from: '', to: '', amountMin: '', amountMax: '', direction: '', suggested: false }); }} />
          <div className="flex flex-col gap-2 px-4 pt-3 empty:hidden">
            {account?.status === 'closed' ? <Alert tone="info" title="Compte fermé">Ce compte est fermé : ses lignes sont en lecture seule.</Alert> : null}
            {polling && waiting ? <Alert tone="info" title="Calcul des propositions en cours">Les propositions arrivent au fil de l’eau, cette page se met à jour toute seule.</Alert> : null}
            {summary === null ? null : <AcceptSummary result={summary} onDismiss={() => { setSummary(null); }} />}
          </div>
          {writable && filters.state === 'unmatched' ? (
            <div className="flex justify-end px-4 pt-2">
              <Button variant="ghost" size="sm" onClick={() => { setPolling(true); void refresh(); }}>
                <Icon icon={RefreshCw} />
                Actualiser les propositions
              </Button>
            </div>
          ) : null}
          <SelectionBar count={chosen.length} onClear={() => { setSelected([]); }}>
            <Button variant="accent" size="sm" onClick={() => { setAccepting(chosen); }}>
              {`Valider ${String(chosen.length)} proposition${chosen.length > 1 ? 's' : ''}`}
            </Button>
          </SelectionBar>
          {lines.data === undefined ? (
            <QueryState query={lines} label="Chargement des lignes" title="Impossible de charger les lignes" />
          ) : items.length === 0 ? (
            <NoRows>{filters.state === 'unmatched' ? 'Aucune ligne à pointer. Importez un relevé ou élargissez les filtres.' : 'Aucune ligne dans cet état.'}</NoRows>
          ) : (
            <>
              <div aria-hidden="true" className="hidden grid-cols-[minmax(0,1fr)_2rem_minmax(0,1fr)] gap-2 px-4 pt-3 text-caption font-semibold text-fg-muted md:grid">
                <span>Relevé bancaire</span>
                <span />
                <span>Écritures de l’agence</span>
              </div>
              <ul aria-label="Relevé bancaire et écritures de l’agence">
                {items.map((line) => (
                  <PointageRow key={line.id} line={line} account={account} selected={selected.includes(line.id)} writable={writable} onToggle={toggle} onAction={onAction} />
                ))}
              </ul>
            </>
          )}
          {lines.data === undefined ? null : (
            <ListFooter
              summary={footer}
              pageSize={perPage}
              onPageSizeChange={(size) => { setPerPage(size); pages.reset(); setSelected([]); }}
              page={pages.page}
              hasPrevious={pages.page > 1}
              hasNext={lines.data.nextCursor !== null}
              onPrevious={() => { pages.previous(); setSelected([]); }}
              onNext={() => { if (lines.data?.nextCursor) { pages.next(lines.data.nextCursor); setSelected([]); } }}
            />
          )}
        </ListTabs>
      </ListCard>
      <AcceptDialog lines={accepting} onDone={(result) => { setSummary(result); setSelected([]); }} onClose={() => { setAccepting(null); }} />
      <MatchDialog line={dialogLine('match')} onClose={closeDialog} />
      <SettleDialog line={dialogLine('settle')} onClose={closeDialog} />
      <IgnoreDialog line={dialogLine('ignore')} account={account} onClose={closeDialog} />
      <UndoDialog line={dialogLine('undo')} onClose={closeDialog} />
      <RestoreDialog line={dialogLine('restore')} onClose={closeDialog} />
    </>
  );
}
