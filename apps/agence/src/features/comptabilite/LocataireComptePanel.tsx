"use client";

import { EmptyState } from "@eguardimmo/ui";
import { BookOpen } from "lucide-react";
import { Kpi, KpiGrid, LinkButton } from "@/features/kit";
import { formatMoney } from "@/features/org/format";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { formatDate } from "@/features/shared/dates";
import { useAccounts, useLedger } from "./hooks";
import { LedgerGroupTable } from "./LedgerGroupTable";
import { balanceText } from "./ledgerView";
import { comptabilitePaths } from "./paths";

const ENTRY_START = "2000-01-01";

export function LocataireComptePanel({ partyId, currency = "EUR" }: { partyId: string; currency?: string }) {
  const accounts = useAccounts();
  const account = accounts.data?.find((item) => item.role === "tenant_receivable");
  const ledger = useLedger(account === undefined ? null : { account: account.id, currency, from: ENTRY_START, to: todayIso(), party: partyId });

  if (accounts.isError) return <QueryFailure error={accounts.error} label="Le compte du locataire" onRetry={accounts.refetch} />;
  if (accounts.data !== undefined && account === undefined) {
    return <EmptyState icon={BookOpen} title="Aucun compte locataire" description="Le plan comptable de l’agence ne comporte pas de compte de créances locataires." />;
  }
  if (ledger.isError) return <QueryFailure error={ledger.error} label="Le compte du locataire" onRetry={ledger.refetch} />;
  const data = ledger.data;
  if (data === undefined) return <LoadingPanel label="Le compte du locataire" />;

  const group = data.groups.at(0);
  return (
    <div className="flex flex-col gap-3">
      <KpiGrid columns={3}>
        <Kpi label="Solde dû" value={balanceText(data.closing, data.account.normalSide)} hint={`au ${formatDate(todayIso())}`} />
        <Kpi label="Total des débits" value={formatMoney(data.debit)} hint="depuis l’entrée" />
        <Kpi label="Total des crédits" value={formatMoney(data.credit)} hint="depuis l’entrée" />
      </KpiGrid>
      {group === undefined ? (
        <EmptyState icon={BookOpen} title="Aucun mouvement" description="Ce locataire n’a encore aucune écriture sur son compte." />
      ) : (
        <LedgerGroupTable group={group} lines={group.lines} complete normalSide={data.account.normalSide} />
      )}
      <div>
        <LinkButton href={comptabilitePaths.ledger} variant="secondary">
          Ouvrir dans le grand livre
        </LinkButton>
      </div>
    </div>
  );
}
