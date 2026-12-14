'use client';

import { Card } from '@eguardimmo/ui';
import { LedgerLines } from '../../../locataires/kit';
import { plural } from '../labels';
import { dashMoney } from './format';
import { lowerMonth } from './months';
import type { BatchSummary } from './schemas';

const minus = (value: BatchSummary['totals']['fees_settled']): string => (value === null || value.amount === 0 ? dashMoney(value) : `−${dashMoney(value)}`);

export function BatchFundsCard({ summary }: { summary: BatchSummary }) {
  const { funds, totals } = summary;
  const title = `Fonds de ${lowerMonth(funds.month)}`;
  return (
    <Card role="region" aria-label={title} className="gap-3">
      <h2 className="text-block-title text-fg">{title}</h2>
      <LedgerLines
        lines={[
          { label: 'Loyers encaissés', value: dashMoney(funds.collected) },
          { label: 'Virements aux mandants', value: minus(totals.net) },
          { label: 'Honoraires de l’agence', value: minus(totals.fees_settled) },
        ]}
        total={{ label: 'Excédent du compte de tiers', value: dashMoney(funds.surplus) }}
      />
      <p className="text-caption text-fg-subtle">
        {funds.trust_account_last4 ? `Compte des mandants •••• ${funds.trust_account_last4}, séparé.` : 'Aucun compte de tiers déclaré.'}
      </p>
    </Card>
  );
}

export function BatchControlsCard({ controls }: { controls: BatchSummary['controls'] }) {
  const { bank_accounts: accounts, mandates, funds } = controls;
  const renew = mandates.to_renew > 0 ? `, dont ${plural(mandates.to_renew, 'à renouveler', 'à renouveler')}` : '';
  return (
    <Card role="region" aria-label="Contrôles" className="gap-3">
      <h2 className="text-block-title text-fg">Contrôles</h2>
      <LedgerLines
        lines={[
          { label: 'Comptes actifs, délai de sécurité passé', value: `${String(accounts.ok)} sur ${String(accounts.total)}` },
          { label: 'Mandats en vigueur', value: `${String(mandates.in_force)} sur ${String(mandates.total)}${renew}` },
          { label: 'Fonds du compte de tiers', value: funds.covered ? 'Suffisants' : 'Écart de cantonnement' },
        ]}
      />
    </Card>
  );
}
