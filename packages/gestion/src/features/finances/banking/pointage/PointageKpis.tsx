'use client';

import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { formatDateFr } from '../../../locataires/kit/dates';
import { useOverview } from '../hooks';
import { moneyText } from '../labels';
import type { BankingOverview } from '../model';
import { QueryState } from '../parts/states';

function accountDetail(account: BankingOverview['account']): string | undefined {
  if (account === null) return undefined;
  const kind = account.ledgerRole === 'trust_bank' ? 'compte des mandants' : 'compte courant';
  return `${kind}, ${account.bankName ?? account.label} ••${account.last4}`;
}

export function PointageKpis({ accountId, unmatchedSelected, onUnmatched }: { accountId: string; unmatchedSelected: boolean; onUnmatched: () => void }) {
  const overview = useOverview(accountId);
  const data = overview.data;
  if (data === undefined) return <QueryState query={overview} label="Chargement des soldes" title="Soldes non vérifiables" />;
  const { suggested, unmatched } = data.counts;
  const gap = data.gap === null ? undefined : data.gap.amount === 0 ? 'aucun écart' : `écart ${moneyText(data.gap)}`;
  return (
    <KpiGrid>
      <KpiCard label="Solde bancaire" value={data.bankBalance === null ? 'Non disponible' : moneyText(data.bankBalance)} detail={accountDetail(data.account)} />
      <KpiCard label="Solde comptable" value={data.bookBalance === null ? 'Non disponible' : moneyText(data.bookBalance)} detail={gap} />
      <KpiCard
        label="À rapprocher"
        value={unmatched}
        detail={suggested === 0 ? 'aucune suggestion' : `dont ${String(suggested)} suggestion${suggested > 1 ? 's' : ''}`}
        selected={unmatchedSelected}
        onSelect={onUnmatched}
      />
      <KpiCard
        label="Dernier relevé"
        value={data.lastStatement === null ? 'Aucun' : formatDateFr(data.lastStatement.periodTo)}
        detail={data.lastStatement?.importedAt ? `importé le ${formatDateFr(data.lastStatement.importedAt.slice(0, 10))}` : undefined}
      />
    </KpiGrid>
  );
}
