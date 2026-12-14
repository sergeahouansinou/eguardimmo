"use client";

import { euroText, parseEuros } from "@eguardimmo/gestion";
import { KeyValueList } from "@/components/ui/KeyValueList";
import { SectionCard } from "@/components/ui/SectionCard";
import { feeBaseText, feeLabel } from "@/features/portefeuille/api/reportingFormat";
import type { UnitContext } from "../../api/schemas";

const AMOUNT = /^\d+([.,]\d{1,2})?$/;

export const typedMinor = (value: string): number => (AMOUNT.test(value.trim()) ? parseEuros(value) : 0);

export interface RecapProps {
  unitLabel: string;
  tenantNames: readonly string[];
  start: string;
  end: string;
  rent: string;
  charges: string;
  deposit: string;
  status: string;
}

export function Recap({ unitLabel, tenantNames, start, end, rent, charges, deposit, status }: RecapProps) {
  const rentMinor = typedMinor(rent);
  const chargesMinor = typedMinor(charges);

  return (
    <div id="recap">
      <SectionCard title="Récapitulatif">
        <KeyValueList
          items={[
            { label: "Lot", value: unitLabel },
            { label: "Locataire", value: tenantNames.join(", ") || "—" },
            { label: "Début", value: start },
            { label: "Période", value: end },
            { label: "Loyer", value: rentMinor > 0 ? euroText(rentMinor) : "—" },
            { label: "Provisions", value: chargesMinor > 0 ? euroText(chargesMinor) : "—" },
            { label: "Dépôt", value: euroText(typedMinor(deposit)) },
            { label: "Loyer charges comprises", value: rentMinor > 0 ? euroText(rentMinor + chargesMinor) : "—" },
            { label: "Statut à la création", value: status },
          ]}
        />
      </SectionCard>
    </div>
  );
}

export function MandateFees({ context }: { context: UnitContext | undefined }) {
  if (context === undefined) return null;
  const { mandate } = context;

  return (
    <div id="honoraires">
      <SectionCard title="Honoraires du mandat">
        {mandate === null ? (
          <p className="text-body text-fg-subtle">Aucun mandat ne couvre ce lot.</p>
        ) : (
          <>
            <KeyValueList items={[{ label: "Taux", value: feeLabel(mandate.fee) }]} />
            <p className="text-caption text-fg-subtle">{`${mandate.fee.kind === "flat" ? "Forfait mensuel" : `Calculés sur ${feeBaseText(mandate.fee)}`}, selon le mandat ${mandate.reference}.`}</p>
          </>
        )}
      </SectionCard>
    </div>
  );
}
