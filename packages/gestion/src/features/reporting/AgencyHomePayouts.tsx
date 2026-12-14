'use client';

import { Badge, Button, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { moneyText } from './labels';
import { reportingPaths } from './paths';
import { CardState } from './parts';
import { usePayoutsOverview } from '../finances/ownerfunds/overview/hooks';
import { dashMoney } from '../finances/ownerfunds/overview/format';
import { currentMonth, lowerMonth } from '../finances/ownerfunds/overview/months';
import { payoutLines } from '../finances/ownerfunds/overview/payoutLines';
import { NoRows, SectionCard, useGestionNavigation } from '../locataires/kit';

const SHOWN = 6;

const ofMonth = (month: string): string => {
  const name = lowerMonth(month);
  return /^[ao]/.test(name) ? `d’${name}` : `de ${name}`;
};

export function AgencyPayoutsPanel() {
  const { Link } = useGestionNavigation();
  const month = currentMonth();
  const payouts = usePayoutsOverview(month);
  const due = (payouts.data?.rows ?? []).filter((row) => row.state !== 'nothing_due').sort((a, b) => b.payable.amount - a.payable.amount);
  const lines = payoutLines(due, [], () => '');

  return (
    <SectionCard
      id="accueil-reversements"
      title={`Reversements ${ofMonth(month)}`}
      aside={payouts.data ? <Button variant="link" asChild><Link href={reportingPaths.payouts}>{`Tout voir, ${String(due.length)}`}</Link></Button> : undefined}
    >
      <CardState query={payouts} loading="Chargement des reversements" failure="Les reversements n’ont pas pu être chargés">
        {due.length === 0 ? (
          <NoRows>Aucun reversement à effectuer ce mois-ci.</NoRows>
        ) : (
          <Table aria-label={`Reversements ${ofMonth(month)}`} scrollLabel="Reversements du mois">
            <TableHead>
              <TableRow>
                <TableHeaderCell>Mandant</TableHeaderCell>
                <TableHeaderCell numeric>Lots</TableHeaderCell>
                <TableHeaderCell numeric>Encaissé</TableHeaderCell>
                <TableHeaderCell numeric>Honoraires</TableHeaderCell>
                <TableHeaderCell numeric>À reverser</TableHeaderCell>
                <TableHeaderCell>État</TableHeaderCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {due.slice(0, SHOWN).map((row, index) => (
                <TableRow key={row.mandant.id}>
                  <TableCell strong>
                    <Link href={reportingPaths.mandant(row.mandant.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{row.mandant.display_name}</Link>
                    <span className="block text-caption font-normal text-fg-subtle">{lines[index]?.legal}</span>
                  </TableCell>
                  <TableCell numeric>{row.unit_count}</TableCell>
                  <TableCell numeric>{moneyText(row.collected)}</TableCell>
                  <TableCell numeric>{dashMoney(row.fees)}</TableCell>
                  <TableCell numeric strong>{moneyText(row.payable)}</TableCell>
                  <TableCell><Badge tone={lines[index]?.tone ?? 'neutral'}>{lines[index]?.stateLabel}</Badge></TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
      </CardState>
    </SectionCard>
  );
}
