"use client";

import { bauxPaths } from "@eguardimmo/gestion";
import type { Lease } from "@eguardimmo/gestion";
import { Button } from "@eguardimmo/ui";
import Link from "next/link";
import { KeyValueList } from "@/components/ui/KeyValueList";
import type { KeyValueItem } from "@/components/ui/KeyValueList";
import { SectionCard } from "@/components/ui/SectionCard";
import { amountText, feeLabel, unitDescription } from "@/features/portefeuille/api/reportingFormat";
import { formatDay } from "@/lib/dates";
import { PAYMENT_METHOD_TEXT, regimeText } from "../../api/format";
import type { LeaseDetail } from "../../api/schemas";

function durationText(months: number): string {
  return months % 12 === 0 ? `${String(months / 12)} ${months > 12 ? "ans" : "an"}` : `${String(months)} mois`;
}

export function ConditionsCard({ lease, record, editable }: { lease: LeaseDetail; record: Lease | undefined; editable: boolean }) {
  const { rent, deposit_held: held, mandate } = lease;
  const deposit = rent?.deposit ? amountText(rent.deposit) : "Aucun";
  const left: KeyValueItem[] = [
    { label: "Type", value: regimeText(lease.regime_key) },
    { label: "Période", value: `du ${formatDay(lease.start_date)}${lease.end_date === null ? "" : ` au ${formatDay(lease.end_date)}`}` },
    { label: "Durée", value: `${durationText(lease.duration_months)}, ${lease.tacit_renewal ? "reconduction tacite" : "sans reconduction tacite"}` },
    { label: "Loyer hors charges", value: rent === null ? "—" : amountText(rent.rent) },
    { label: "Provisions", value: rent === null ? "—" : amountText(rent.charges) },
    { label: "Dépôt de garantie", value: held === null || held.amount === 0 ? deposit : `${deposit}, ${amountText(held)} détenus` },
  ];
  const right: KeyValueItem[] = [
    { label: "Échéance", value: `Le ${lease.due_day === 1 ? "1er" : String(lease.due_day)} du mois, ${lease.billing_timing === "advance" ? "terme à échoir" : "terme échu"}` },
    { label: "Paiement", value: lease.payment_method === null ? "—" : PAYMENT_METHOD_TEXT[lease.payment_method] },
    { label: "Révision", value: lease.next_revision_on === null ? "Aucune révision prévue" : `${lease.revision_index?.toUpperCase() ?? "Indexation"}, le ${formatDay(lease.next_revision_on)}` },
    { label: "Honoraires", value: mandate === null ? "Aucun mandat" : feeLabel(mandate.fee) },
    { label: "Garant", value: lease.guarantors.map((party) => party.display_name).join(", ") || "Aucun" },
    ...(record === undefined ? [] : [{ label: "Encadrement", value: record.rentControl === "" ? "Non concerné" : record.rentControl }]),
    ...(lease.unit === null ? [] : [{ label: "Logement", value: unitDescription(lease.unit) }]),
  ];

  return (
    <SectionCard
      title="Conditions"
      action={
        editable ? (
          <Button asChild variant="ghost" size="sm">
            <Link href={bauxPaths.edit(lease.id)}>Modifier les conditions</Link>
          </Button>
        ) : undefined
      }
    >
      <div className="grid grid-cols-1 gap-x-6 gap-y-2 sm:grid-cols-2">
        <KeyValueList items={left} />
        <KeyValueList items={right} />
      </div>
    </SectionCard>
  );
}
