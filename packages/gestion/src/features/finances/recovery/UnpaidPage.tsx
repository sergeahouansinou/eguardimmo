'use client';

import { Badge, Button, Card, Checkbox, EmptyState, Icon, Select, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, TextField } from '@eguardimmo/ui';
import { Download, FolderPlus, Hourglass, PartyPopper } from 'lucide-react';
import { useState } from 'react';
import { DebtorsOverview } from './DebtorsOverview';
import { OpenCaseDialog } from './OpenCaseDialog';
import { RecoverySections } from './RecoverySections';
import { useRecoveryPermissions, useUnpaid } from './hooks';
import { ageTone, daysLabel, receivableTarget, receivableTitle } from './labels';
import { parseMinimum } from './minimum';
import type { UnpaidItem } from './model';
import { recoveryPaths } from './paths';
import { groupSelection } from './selection';
import { AGE_OPTIONS, ALL_AGES, filterUnpaid, isAgeFilter } from './unpaidView';
import type { AgeFilter } from './unpaidView';
import { CursorPager, useCursorPages } from '../rent/CursorPager';
import { moneyText } from '../rent/labels';
import { useLeaseChoices } from '../rent/useLeaseChoices';
import { LinkButton, ListLoading, LoadError, NoRows, PageHeader, useGestionNavigation, useNotify } from '../../locataires/kit';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { formatDateFr } from '../../locataires/kit/dates';
import { links } from '../../locataires/kit/links';

const ALL = 'toutes';

export function UnpaidPage() {
  const permissions = useRecoveryPermissions();
  const notify = useNotify();
  const choices = useLeaseChoices();
  const pages = useCursorPages();
  const [leaseId, setLeaseId] = useState(ALL);
  const [age, setAge] = useState<AgeFilter>(ALL_AGES);
  const [minimumText, setMinimumText] = useState('');
  const [selected, setSelected] = useState<ReadonlyMap<string, UnpaidItem>>(new Map());
  const [confirming, setConfirming] = useState(false);

  const unpaid = useUnpaid({ after: pages.cursor, leaseId: leaseId === ALL ? undefined : leaseId });
  const rows = unpaid.data?.items ?? [];
  const minimum = parseMinimum(minimumText, rows[0]?.outstanding.currency ?? 'EUR');
  const visible = filterUnpaid(rows, age, minimum);
  const selection = groupSelection([...selected.values()]);
  const selectedItems = [...selected.values()];
  const firstSelected = selectedItems[0];
  const selectedTotal = firstSelected ? moneyText({ currency: firstSelected.outstanding.currency, amount: selectedItems.reduce((sum, item) => sum + item.outstanding.amount, 0) }) : '';

  const toggle = (item: UnpaidItem, checked: boolean) => {
    setSelected((current) => {
      const next = new Map(current);
      if (checked) next.set(item.itemId, item);
      else next.delete(item.itemId);
      return next;
    });
  };

  const exportCsv = () => {
    const lines = visible.map((row) => [row.partyName ?? 'Locataire inconnu', row.leaseReference ?? '', receivableTitle(row), formatDateFr(row.dueDate), String(row.daysOverdue), moneyText(row.total), moneyText(row.outstanding), row.caseRef?.number ?? '']);
    downloadCsv('impayes.csv', toCsv(['Locataire', 'Bail', 'Créance', 'Échéance', 'Ancienneté (jours)', 'Total', 'Reste dû', 'Dossier'], lines));
    notify({ title: 'Export prêt', description: `${String(lines.length)} ligne${lines.length > 1 ? 's' : ''} dans impayes.csv.` });
  };

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Finances' }, { label: 'Impayés' }]}
        title="Impayés"
        subtitle="Échéances et factures échues non soldées, reste dû lu au grand livre. Sélectionnez des créances d’un même locataire pour ouvrir un dossier de recouvrement."
        actions={
          <>
            <Button variant="secondary" aria-label="Exporter les impayés" disabled={visible.length === 0} onClick={exportCsv}>
              <Icon icon={Download} />
              Exporter
            </Button>
            <LinkButton href={recoveryPaths.agedBalance} icon={Hourglass}>
              Balance âgée
            </LinkButton>
            {permissions.write ? (
              <Button variant="primary" disabled={selected.size === 0} onClick={() => { setConfirming(true); }}>
                <Icon icon={FolderPlus} />
                {selected.size > 0 ? `Ouvrir un dossier (${String(selected.size)})` : 'Ouvrir un dossier'}
              </Button>
            ) : null}
          </>
        }
      />
      <RecoverySections current="unpaid" />
      <DebtorsOverview />
      <Card role="region" aria-label="Impayés" className="gap-3">
        <div className="grid grid-cols-1 items-end gap-2 sm:grid-cols-2 lg:grid-cols-4">
          <Select
            label="Bail"
            hideLabel
            placeholder="Bail"
            value={leaseId}
            onValueChange={(value) => { setLeaseId(value); pages.reset(); }}
            searchable
            searchPlaceholder="Rechercher un bail"
            options={[{ value: ALL, label: 'Tous les baux' }, ...choices.options]}
          />
          <Select label="Ancienneté" hideLabel placeholder="Ancienneté" value={age} onValueChange={(value) => { if (isAgeFilter(value)) setAge(value); }} options={AGE_OPTIONS} />
          <TextField
            label="Montant minimum"
            hideLabel
            placeholder="Montant minimum, ex. 500"
            inputMode="decimal"
            value={minimumText}
            error={minimum.kind === 'invalid' ? 'Saisissez un montant, ex. 500 ou 450,50' : undefined}
            onChange={(event) => { setMinimumText(event.target.value); }}
          />
        </div>
        {unpaid.isError ? <LoadError title={unpaid.error?.message ?? 'Les impayés n’ont pas pu être chargés'} /> : null}
        {unpaid.isPending && !unpaid.isError ? <ListLoading label="Chargement des impayés" /> : null}
        {unpaid.data && rows.length === 0 ? (
          <EmptyState icon={PartyPopper} title="Aucun impayé" description={leaseId === ALL ? 'Toutes les échéances et factures échues sont soldées.' : 'Aucune créance échue impayée pour ce bail.'} />
        ) : null}
        {unpaid.data && rows.length > 0 && visible.length === 0 ? <NoRows>Aucune créance de cette page ne correspond aux filtres.</NoRows> : null}
        {selected.size > 0 ? (
          <div role="status" className="flex flex-nowrap items-center justify-between gap-3 overflow-hidden rounded-md bg-action-subtle px-3 py-2 text-body text-action-on-subtle">
            <span className="flex min-w-0 items-baseline gap-1">
              <span className="min-w-0 truncate">
                <span className="hidden sm:inline">{`${String(selected.size)} ${selected.size > 1 ? 'créances sélectionnées' : 'créance sélectionnée'} · `}</span>
                Total<span className="hidden sm:inline"> sélectionné</span>{' : '}
              </span>
              <strong className="shrink-0 tabular-nums">{selectedTotal}</strong>
            </span>
            <Button variant="ghost" size="sm" className="shrink-0" onClick={() => { setSelected(new Map()); }}>Désélectionner</Button>
          </div>
        ) : null}
        {visible.length > 0 ? (
          <Table aria-label="Créances impayées">
            <TableHead>
              <TableRow>
                <TableHeaderCell><span className="sr-only">Sélection</span></TableHeaderCell>
                <TableHeaderCell>Locataire</TableHeaderCell>
                <TableHeaderCell>Bail</TableHeaderCell>
                <TableHeaderCell>Créance</TableHeaderCell>
                <TableHeaderCell>Échéance</TableHeaderCell>
                <TableHeaderCell>Ancienneté</TableHeaderCell>
                <TableHeaderCell numeric>Total</TableHeaderCell>
                <TableHeaderCell numeric>Reste dû</TableHeaderCell>
                <TableHeaderCell>Dossier</TableHeaderCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {visible.map((row) => (
                <UnpaidRow key={row.itemId} row={row} writable={permissions.write} checked={selected.has(row.itemId)} onToggle={toggle} />
              ))}
            </TableBody>
          </Table>
        ) : null}
        <CursorPager pages={pages} nextCursor={unpaid.data?.nextAfter ?? null} label="Pagination des impayés" />
      </Card>
      <OpenCaseDialog open={confirming} selection={selection} onClose={() => { setConfirming(false); }} onOpened={() => { setConfirming(false); setSelected(new Map()); }} />
    </>
  );
}

function UnpaidRow({ row, writable, checked, onToggle }: { row: UnpaidItem; writable: boolean; checked: boolean; onToggle: (item: UnpaidItem, checked: boolean) => void }) {
  const { Link } = useGestionNavigation();
  const selectable = writable && row.caseRef === null && row.partyId !== null;
  return (
    <TableRow>
      <TableCell>
        {selectable ? <Checkbox label={`Sélectionner ${receivableTarget(row)} de ${row.partyName ?? 'locataire inconnu'}`} hideLabel checked={checked} onChange={(event) => { onToggle(row, event.target.checked); }} /> : null}
      </TableCell>
      <TableCell strong>{row.partyName ?? 'Locataire inconnu'}</TableCell>
      <TableCell>{row.leaseReference ?? '—'}</TableCell>
      <TableCell>
        {receivableTitle(row)}
        {row.type === 'invoice' && row.issuedOn ? <span className="block text-caption text-fg-subtle">{`émise le ${formatDateFr(row.issuedOn)}`}</span> : null}
      </TableCell>
      <TableCell>{formatDateFr(row.dueDate)}</TableCell>
      <TableCell><Badge tone={ageTone(row.daysOverdue)}>{daysLabel(row.daysOverdue)}</Badge></TableCell>
      <TableCell numeric>{moneyText(row.total)}</TableCell>
      <TableCell numeric className="text-fg-danger">{moneyText(row.outstanding)}</TableCell>
      <TableCell>
        {row.caseRef ? (
          <Link href={recoveryPaths.case(row.caseRef.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{row.caseRef.number}</Link>
        ) : (
          <span className="text-caption text-fg-subtle">Aucun</span>
        )}
      </TableCell>
    </TableRow>
  );
}
