"use client";

import { tenantRequestsPaths } from "@eguardimmo/gestion";
import { Alert, Badge, Button, Skeleton } from "@eguardimmo/ui";
import { ClipboardCheck } from "lucide-react";
import Link from "next/link";
import { ListRow } from "@/components/ui/ListRow";
import { SectionCard } from "@/components/ui/SectionCard";
import { formatDay } from "@/lib/dates";
import { useInspectionList, useLocation } from "../../api/queries";
import type { LeaseDetail } from "../../api/schemas";

export function InspectionsCard({ lease }: { lease: LeaseDetail }) {
  const { canWrite } = useLocation();
  const query = useInspectionList({ lease: lease.id, view: "all", sort: "date", direction: "desc", page: 1, per_page: 100 }, canWrite);
  const rows = query.data?.data ?? [];

  return (
    <SectionCard
      title="États des lieux"
      action={
        canWrite && lease.phase !== "draft" ? (
          <Button asChild variant="secondary" size="sm">
            <Link href={tenantRequestsPaths.inspectionNew(lease.id)}>Nouvel état des lieux</Link>
          </Button>
        ) : undefined
      }
    >
      {canWrite ? null : <p className="text-body text-fg-subtle">Les états des lieux sont réservés au propriétaire, à l’administrateur et au gestionnaire de l’organisation.</p>}
      {canWrite && query.isError ? <Alert tone="danger" title="Les états des lieux n’ont pas pu être chargés">Rechargez la page. Si le problème persiste, contactez le support.</Alert> : null}
      {canWrite && query.isPending ? <Skeleton shape="block" className="h-24" /> : null}
      {query.data && rows.length === 0 ? <p className="text-body text-fg-subtle">Aucun état des lieux pour ce bail.</p> : null}
      <div>
        {rows.map((row) => (
          <ListRow
            key={row.id}
            icon={ClipboardCheck}
            title={<Link href={tenantRequestsPaths.inspection(row.id)} className="hover:underline">{row.kind === "entry" ? "État des lieux d’entrée" : "État des lieux de sortie"}</Link>}
            caption={`${formatDay(row.performed_on)}${row.published_on === null ? " · non publié" : " · publié au locataire"}`}
            trailing={<Badge tone={row.state === "signed" ? "success" : "neutral"}>{row.state === "signed" ? "Signé" : "Non signé"}</Badge>}
          />
        ))}
      </div>
    </SectionCard>
  );
}
