'use client';

import { Card, EntityCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { ownerFundsPaths } from '../paths';
import type { Money } from '../model';
import { LedgerLines, useGestionNavigation } from '../../../locataires/kit';
import { formatDateFr } from '../../../locataires/kit/dates';
import { dashMoney, taxText } from './format';
import type { PayoutDetail } from './schemas';

const surfaceText = (hundredths: number | null): string => (hundredths === null ? '' : `, ${(hundredths / 100).toLocaleString('fr-FR')} m²`);

const minus = (value: Money | null): string => (value === null || value.amount === 0 ? dashMoney(value) : `−${dashMoney(value)}`);

function uncollectedText(detail: PayoutDetail): string {
  return detail.units
    .filter((line) => line.collected.amount < line.called.amount)
    .map((line) => {
      const name = line.unit?.reference ?? 'Un montant sans lot';
      const state = line.collected.amount === 0 ? 'n’est pas encaissé' : 'n’est pas entièrement encaissé';
      const fees = line.fees_on_uncollected && line.fees_on_uncollected.amount > 0 ? `, avec ses ${dashMoney(line.fees_on_uncollected)} d’honoraires` : '';
      return `${name} ${state} : le solde sera reversé après paiement${fees}.`;
    })
    .join(' ');
}

export function UnitLinesCard({ detail }: { detail: PayoutDetail }) {
  const hint = uncollectedText(detail);
  return (
    <Card role="region" aria-label="Détail par lot" className="gap-3">
      <h2 className="text-block-title text-fg">Détail par lot</h2>
      {detail.units.length === 0 ? <p className="text-body text-fg-subtle">Aucun lot sur ce mois.</p> : null}
      {detail.units.length > 0 ? (
        <Table density="list" aria-label="Détail par lot">
          <TableHead>
            <TableRow>
              <TableHeaderCell>Lot</TableHeaderCell>
              <TableHeaderCell>Locataire</TableHeaderCell>
              <TableHeaderCell>Date</TableHeaderCell>
              <TableHeaderCell numeric>Appelé</TableHeaderCell>
              <TableHeaderCell numeric>Encaissé</TableHeaderCell>
              <TableHeaderCell numeric>Honoraires</TableHeaderCell>
              <TableHeaderCell numeric>Net</TableHeaderCell>
            </TableRow>
          </TableHead>
          <TableBody>
            {detail.units.map((line) => (
              <TableRow key={line.unit?.id ?? 'sans-lot'}>
                <TableCell>
                  <EntityCell title={line.unit ? `${line.unit.reference}${surfaceText(line.unit.surface_hundredths)}` : 'Sans lot'} subtitle={line.unit?.property_name ?? undefined} />
                </TableCell>
                <TableCell>{line.tenants.map((tenant) => tenant.display_name).join(', ') || '—'}</TableCell>
                <TableCell>{formatDateFr(line.collected_on)}</TableCell>
                <TableCell numeric>{dashMoney(line.called)}</TableCell>
                <TableCell numeric>{dashMoney(line.collected)}</TableCell>
                <TableCell numeric>{dashMoney(line.fees)}</TableCell>
                <TableCell numeric>{dashMoney(line.net)}</TableCell>
              </TableRow>
            ))}
            <TableRow total>
              <TableCell strong>Total</TableCell>
              <TableCell />
              <TableCell />
              <TableCell numeric>{dashMoney(detail.totals.called)}</TableCell>
              <TableCell numeric>{dashMoney(detail.totals.collected)}</TableCell>
              <TableCell numeric>{dashMoney(detail.totals.fees)}</TableCell>
              <TableCell numeric>{dashMoney(detail.totals.net)}</TableCell>
            </TableRow>
          </TableBody>
        </Table>
      ) : null}
      {hint ? <p className="text-caption text-fg-subtle">{hint}</p> : null}
    </Card>
  );
}

export function CalculationCard({ detail, reversible }: { detail: PayoutDetail; reversible: Money | null }) {
  const { calculation } = detail;
  const differs = reversible !== null && calculation.net !== null && reversible.amount !== calculation.net.amount;
  return (
    <Card role="region" aria-label="Calcul du reversement" className="gap-3">
      <h2 className="text-block-title text-fg">Calcul du reversement</h2>
      <LedgerLines
        lines={[
          { label: 'Loyers encaissés', value: dashMoney(calculation.collected) },
          { label: 'Honoraires HT', value: minus(calculation.fees_net) },
          { label: `TVA ${taxText(detail.tax_rate_pcm)}`, value: minus(calculation.fees_tax) },
          { label: 'Travaux déduits', value: minus(calculation.works) },
        ]}
        total={{ label: 'Net du mois', value: dashMoney(calculation.net) }}
      />
      {differs ? (
        <p className="text-caption text-fg-subtle">{`Le net reversable du compte, ${dashMoney(reversible)}, tient aussi compte des retenues, des reports et des virements en cours.`}</p>
      ) : null}
      {calculation.net === null ? <p className="text-caption text-fg-subtle">Les honoraires de ce mois ne sont pas encore calculés.</p> : null}
    </Card>
  );
}

export function BeneficiaryCard({ name, bankLast4 }: { name: string; bankLast4: string | null }) {
  return (
    <Card role="region" aria-label="Bénéficiaire" className="gap-3">
      <h2 className="text-block-title text-fg">Bénéficiaire</h2>
      <LedgerLines
        lines={[
          { label: 'Mandant', value: name },
          { label: 'Compte', value: bankLast4 === null ? 'Aucun compte valide' : `IBAN •••• ${bankLast4}` },
          { label: 'Libellé', value: 'Attribué à la validation du lot' },
          { label: 'Mode', value: 'Virement bancaire' },
        ]}
      />
    </Card>
  );
}

export function PreviousPayoutsCard({ mandantId, previous }: { mandantId: string; previous: PayoutDetail['previous'] }) {
  const { Link } = useGestionNavigation();
  return (
    <Card role="region" aria-label="Reversements précédents" className="gap-3">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <h2 className="text-block-title text-fg">Reversements précédents</h2>
        {previous.total > 0 ? (
          <Link href={`${ownerFundsPaths.payouts}?onglet=reverses&mandant=${encodeURIComponent(mandantId)}`} className="text-body text-action-on-subtle underline-offset-2 hover:underline">
            {`Tout voir, ${String(previous.total)}`}
          </Link>
        ) : null}
      </div>
      {previous.items.length === 0 ? <p className="text-body text-fg-subtle">Aucun reversement exécuté.</p> : null}
      <ul className="flex flex-col">
        {previous.items.map((item) => (
          <li key={item.id} className="flex items-start justify-between gap-2 border-b border-line py-2 last:border-b-0">
            <span className="min-w-0">
              <Link href={ownerFundsPaths.batch(item.batch_id)} className="text-body text-fg underline-offset-2 hover:underline">
                {`${item.batch_number ?? 'Lot'}${item.status === 'returned' ? ', retour bancaire' : ''}`}
              </Link>
              <span className="block text-caption text-fg-subtle">{`${formatDateFr(item.executed_on)} · ${dashMoney(item.fees_settled)} d’honoraires`}</span>
            </span>
            <span className="text-body-strong text-fg tabular-nums">{dashMoney(item.net)}</span>
          </li>
        ))}
      </ul>
    </Card>
  );
}
