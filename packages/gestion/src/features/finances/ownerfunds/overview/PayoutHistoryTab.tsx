'use client';

import { Badge, Button, EmptyState, EntityCell, ListFooter, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { Send } from 'lucide-react';
import { ownerFundsPaths } from '../paths';
import { useCursorPages } from '../../rent/CursorPager';
import { ListLoading, LoadError, useGestionNavigation } from '../../../locataires/kit';
import { formatDateFr } from '../../../locataires/kit/dates';
import { legalText } from './format';
import { usePayoutHistory } from './hooks';
import { amountText, bankText } from './payoutLines';

export function PayoutHistoryTab({ mandantId, onClearMandant }: { mandantId: string; onClearMandant: () => void }) {
  const { Link } = useGestionNavigation();
  const pages = useCursorPages();
  const history = usePayoutHistory(mandantId === '' ? null : mandantId, pages.cursor);
  const rows = history.data?.data ?? [];
  const next = history.data?.meta.next_cursor ?? null;

  if (history.isError) return <div className="p-4"><LoadError title={history.error?.message ?? 'Les reversements n’ont pas pu être chargés'} /></div>;
  if (!history.data) return <div className="p-4"><ListLoading label="Chargement des reversements exécutés" /></div>;

  return (
    <>
      {mandantId === '' ? null : (
        <p className="px-4 pt-3 text-caption text-fg-subtle">
          {`Reversements de ${rows[0]?.mandant.display_name ?? 'ce mandant'}. `}
          <Button variant="link" onClick={() => { pages.reset(); onClearMandant(); }}>Voir tous les mandants</Button>
        </p>
      )}
      {rows.length === 0 ? (
        <div className="p-4"><EmptyState icon={Send} title="Aucun reversement exécuté" description="Les virements exécutés depuis un lot apparaissent ici." /></div>
      ) : (
        <Table density="list" aria-label="Reversements exécutés">
          <TableHead>
            <TableRow>
              <TableHeaderCell>Mandant</TableHeaderCell>
              <TableHeaderCell>Lot</TableHeaderCell>
              <TableHeaderCell numeric>Montant</TableHeaderCell>
              <TableHeaderCell numeric>Honoraires</TableHeaderCell>
              <TableHeaderCell>Compte</TableHeaderCell>
              <TableHeaderCell>Exécuté le</TableHeaderCell>
              <TableHeaderCell>Référence bancaire</TableHeaderCell>
              <TableHeaderCell>État</TableHeaderCell>
            </TableRow>
          </TableHead>
          <TableBody>
            {rows.map((row) => (
              <TableRow key={row.id}>
                <TableCell>
                  <EntityCell
                    title={<Link href={ownerFundsPaths.mandant(row.mandant.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{row.mandant.display_name}</Link>}
                    subtitle={legalText(row.mandant)}
                  />
                </TableCell>
                <TableCell>
                  <Link href={ownerFundsPaths.batch(row.batch_id)} className="text-action-on-subtle underline-offset-2 hover:underline">{row.batch_number ?? 'Lot'}</Link>
                </TableCell>
                <TableCell numeric strong>{amountText(row.net)}</TableCell>
                <TableCell numeric>{amountText(row.fees_settled)}</TableCell>
                <TableCell>{bankText(row.bank_last4)}</TableCell>
                <TableCell>{formatDateFr(row.executed_on)}</TableCell>
                <TableCell>{row.bank_reference ?? '—'}</TableCell>
                <TableCell><Badge tone={row.status === 'paid' ? 'success' : 'danger'}>{row.status === 'paid' ? 'Reversé' : 'Retour bancaire'}</Badge></TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      )}
      <ListFooter
        summary={`${String(rows.length)} reversement${rows.length > 1 ? 's' : ''} affiché${rows.length > 1 ? 's' : ''}`}
        hasPrevious={pages.page > 1}
        hasNext={next !== null}
        onPrevious={pages.previous}
        onNext={() => { if (next !== null) pages.next(next); }}
      />
    </>
  );
}
