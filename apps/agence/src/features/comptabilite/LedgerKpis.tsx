"use client";

import { KpiCard, KpiGrid } from "@eguardimmo/ui";
import { formatMoney } from "@/features/org/format";
import { formatDate } from "@/features/shared/dates";
import { formatDayMonth } from "@/lib/dates";
import { useNextPayout, useSummary, useTrustReconciliation } from "./api/hooks";

interface Props {
  currency: string;
  debtorsSelected: boolean;
  onDebtors: () => void;
  onUnmatched: () => void;
}

export function LedgerKpis({ currency, debtorsSelected, onDebtors, onUnmatched }: Props) {
  const summary = useSummary(currency);
  const payout = useNextPayout();
  const trust = useTrustReconciliation();
  if (summary.isError) return <p role="alert" className="text-body text-fg-danger">Les soldes de synthèse sont non vérifiables pour le moment.</p>;
  const data = summary.data;
  if (data === undefined) return null;

  const payoutText = () => {
    if (payout.isError) return "date de reversement non vérifiable";
    if (payout.data === undefined) return undefined;
    return payout.data === null ? "aucun reversement prévu" : `à reverser le ${formatDayMonth(payout.data)}`;
  };
  const trustText = () => {
    if (trust.isError) return "rapprochement non vérifiable";
    if (trust.data === undefined) return undefined;
    if (!trust.data.hasTrustAccount) return "aucun compte mandants suivi";
    return trust.data.lastReconciledOn === null ? "jamais rapproché" : `rapproché au ${formatDayMonth(trust.data.lastReconciledOn)}`;
  };

  return (
    <KpiGrid>
      <KpiCard
        label="Dettes locataires"
        value={formatMoney(data.tenantDebts)}
        tone="danger"
        detail={`${String(data.debtorAccounts)} ${data.debtorAccounts > 1 ? "comptes débiteurs" : "compte débiteur"}`}
        action="Voir"
        selected={debtorsSelected}
        onSelect={onDebtors}
      />
      <KpiCard label="Dû aux mandants" value={formatMoney(data.ownerPayable)} detail={payoutText()} />
      <KpiCard label="Banque mandants" value={formatMoney(data.trustBank)} detail={trustText()} />
      <KpiCard
        label="Écritures non lettrées"
        value={data.unmatched.count}
        detail={data.unmatched.since === null ? "tout est lettré" : `depuis le ${formatDate(data.unmatched.since)}`}
        action="Lettrer"
        onSelect={onUnmatched}
      />
    </KpiGrid>
  );
}
