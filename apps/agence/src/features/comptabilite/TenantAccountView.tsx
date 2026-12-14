"use client";

import { TenantAccountPage, useDebtorAccount } from "@eguardimmo/gestion";
import type { TenantAccountPageTarget } from "@eguardimmo/gestion";
import { ExportButton, useToast } from "@eguardimmo/ui";
import { todayIso } from "@/features/org/today";
import { downloadCsv, toCsv } from "@/lib/csv";
import { ledgerCsvRows } from "./ledgerView";
import { LocataireComptePanel } from "./LocataireComptePanel";
import { useTenantLedger } from "./useTenantLedger";

export function TenantStatementButton({ partyId, currency }: { partyId: string; currency: string }) {
  const { ledger } = useTenantLedger(partyId, currency);
  const toast = useToast();
  const data = ledger.data;

  return (
    <ExportButton
      label="Relevé de compte"
      disabled={data === undefined || data.groups.length === 0}
      onExport={() => {
        if (data === undefined) return;
        const filename = `releve-de-compte-${todayIso()}.csv`;
        downloadCsv(filename, toCsv(["Tiers", "Date", "Journal", "Pièce", "Libellé", "Débit", "Crédit", "Solde", "Lettrage"], ledgerCsvRows(data, data.groups)));
        toast.show({ title: "Relevé prêt", description: filename });
      }}
    />
  );
}

export function TenantAccountView(target: TenantAccountPageTarget) {
  const account = useDebtorAccount(target.partyId);
  const currency = account.data?.balanceDue.currency ?? "EUR";

  return (
    <TenantAccountPage
      {...target}
      statement={<TenantStatementButton partyId={target.partyId} currency={currency} />}
      ledger={<LocataireComptePanel key={target.partyId} partyId={target.partyId} currency={currency} />}
    />
  );
}
