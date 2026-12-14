'use client';

import { Badge, EntityCell, IconButton, Menu, MenuContent, MenuItem, MenuTrigger, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { Calculator, Eye, FilePen, MoreHorizontal } from 'lucide-react';
import { ownerFundsPaths } from '../paths';
import { useGestionNavigation } from '../../../locataires/kit';
import { formatDateFr } from '../../../locataires/kit/dates';
import { basisText, dashMoney, legalText } from './format';
import type { FeesOverview } from './schemas';

export type FeeLine = FeesOverview['rows'][number];

export function rateOfTerm(term: FeeLine['term']): string {
  if (!term) return 'Aucun barème';
  if (term.kind === 'flat') return `Forfait ${dashMoney(term.flat_amount)}`;
  return term.basis_points === null ? '—' : `${basisText(term.basis_points)} ${term.tax_mode === 'incl_tax' ? 'TTC' : 'HT'}`;
}

export function sourceText(line: FeeLine): string {
  if (line.source === 'statement') return 'Relevé posé';
  if (line.source === 'mixed') return 'Partiellement posé';
  return line.scheduled_on ? `Retenus le ${formatDateFr(line.scheduled_on).slice(0, 5)}` : 'Estimés';
}

export function FeesRowsTable({ overview }: { overview: FeesOverview }) {
  const { Link } = useGestionNavigation();
  const { rows, totals } = overview;
  return (
    <Table density="list" aria-label="Honoraires par mandant">
      <TableHead>
        <TableRow>
          <TableHeaderCell>Mandant</TableHeaderCell>
          <TableHeaderCell>Mandat</TableHeaderCell>
          <TableHeaderCell>Taux</TableHeaderCell>
          <TableHeaderCell numeric>Loyers encaissés</TableHeaderCell>
          <TableHeaderCell numeric>Honoraires TTC</TableHeaderCell>
          <TableHeaderCell numeric>À prélever après encaissement</TableHeaderCell>
          <TableHeaderCell>État</TableHeaderCell>
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((line) => (
          <TableRow key={line.mandate.id}>
            <TableCell>
              <EntityCell
                title={<Link href={ownerFundsPaths.mandant(line.mandant.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{line.mandant.display_name}</Link>}
                subtitle={legalText(line.mandant)}
              />
            </TableCell>
            <TableCell>{line.mandate.reference}</TableCell>
            <TableCell>{rateOfTerm(line.term)}</TableCell>
            <TableCell numeric>{dashMoney(line.collected)}</TableCell>
            <TableCell numeric strong>{dashMoney(line.fees)}</TableCell>
            <TableCell numeric>{dashMoney(line.fees_on_uncollected)}</TableCell>
            <TableCell><Badge tone={line.source === 'statement' ? 'success' : 'info'}>{sourceText(line)}</Badge></TableCell>
            <TableCell>
              <Menu>
                <MenuTrigger asChild>
                  <IconButton label={`Plus d’actions pour le mandat ${line.mandate.reference}`} icon={MoreHorizontal} />
                </MenuTrigger>
                <MenuContent>
                  <MenuItem icon={Eye} href={ownerFundsPaths.mandant(line.mandant.id)}>Voir le compte</MenuItem>
                  <MenuItem icon={Calculator} href={`${ownerFundsPaths.simulation}?mandat=${encodeURIComponent(line.mandate.id)}`}>Simuler un barème</MenuItem>
                  <MenuItem icon={FilePen} href={`${ownerFundsPaths.amendment}?mandat=${encodeURIComponent(line.mandate.id)}`}>Passer un avenant</MenuItem>
                </MenuContent>
              </Menu>
            </TableCell>
          </TableRow>
        ))}
        {rows.length > 0 ? (
          <TableRow total>
            <TableCell strong>Total</TableCell>
            <TableCell />
            <TableCell />
            <TableCell numeric>{dashMoney(totals.collected)}</TableCell>
            <TableCell numeric>{dashMoney(totals.fees)}</TableCell>
            <TableCell numeric>{dashMoney(totals.fees_on_uncollected)}</TableCell>
            <TableCell />
            <TableCell />
          </TableRow>
        ) : null}
      </TableBody>
    </Table>
  );
}
