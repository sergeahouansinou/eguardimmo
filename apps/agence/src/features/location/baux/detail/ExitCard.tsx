"use client";

import { bauxPaths } from "@eguardimmo/gestion";
import { Button } from "@eguardimmo/ui";
import { LogOut } from "lucide-react";
import Link from "next/link";
import { KeyValueList } from "@/components/ui/KeyValueList";
import { SectionCard } from "@/components/ui/SectionCard";
import { dayText } from "@/features/portefeuille/api/reportingFormat";
import { plural } from "@/features/portefeuille/labels";
import type { LeaseDetail } from "../../api/schemas";

export function ExitCard({ lease }: { lease: LeaseDetail }) {
  const { notice } = lease;
  const reachable = lease.phase === "running" || lease.phase === "notice" || lease.phase === "ended";

  return (
    <SectionCard
      title="Sortie du locataire"
      action={
        reachable ? (
          <Button asChild variant="secondary" size="sm">
            <Link href={bauxPaths.exit(lease.id)}>
              <LogOut aria-hidden="true" className="size-4" />
              {notice === null ? "Préavis et sortie" : "Suivre la sortie"}
            </Link>
          </Button>
        ) : undefined
      }
    >
      {notice === null ? (
        <p className="text-body text-fg-subtle">{lease.phase === "ended" ? "Bail terminé, aucun préavis enregistré." : "Aucun préavis enregistré pour ce bail."}</p>
      ) : (
        <KeyValueList
          columns={2}
          items={[
            { label: "Préavis reçu le", value: dayText(notice.received_on) },
            { label: "Donné par", value: notice.given_by === null ? "—" : notice.given_by === "tenant" ? "Le locataire" : "Le bailleur" },
            { label: "Durée du préavis", value: notice.months === null ? "—" : plural(notice.months, "mois", "mois") },
            { label: "Départ", value: dayText(notice.departure_on) },
          ]}
        />
      )}
    </SectionCard>
  );
}
