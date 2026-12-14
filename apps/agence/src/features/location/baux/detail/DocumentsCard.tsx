"use client";

import { Alert, Badge, Button, Skeleton } from "@eguardimmo/ui";
import { FileText } from "lucide-react";
import Link from "next/link";
import { ListRow } from "@/components/ui/ListRow";
import { SectionCard } from "@/components/ui/SectionCard";
import { agenceRoutes } from "@/espace/routes";
import { formatDay } from "@/lib/dates";
import { useLeaseDocuments, useLocation, useSharedDocuments } from "../../api/queries";
import type { LeaseDetail } from "../../api/schemas";

const PREVIEW = 3;

export function DocumentsCard({ lease, preview, onSeeAll }: { lease: LeaseDetail; preview: boolean; onSeeAll?: () => void }) {
  const { canWrite } = useLocation();
  const documents = useLeaseDocuments(lease.id);
  const shares = useSharedDocuments(lease.id, canWrite);
  const rows = documents.data ?? [];
  const shared = new Set((shares.data ?? []).filter((share) => share.revoked_at === null).map((share) => share.stored_file_id));
  const shown = preview ? rows.slice(0, PREVIEW) : rows;

  return (
    <SectionCard
      title="Documents du bail"
      action={
        preview && onSeeAll ? (
          <Button variant="ghost" size="sm" onClick={onSeeAll}>{`Tout voir, ${String(lease.counts.documents)}`}</Button>
        ) : (
          <Button asChild variant="ghost" size="sm">
            <Link href={agenceRoutes.documents}>Tous les documents</Link>
          </Button>
        )
      }
    >
      {documents.isError ? <Alert tone="danger" title="Les documents n’ont pas pu être chargés">Rechargez la page. Si le problème persiste, contactez le support.</Alert> : null}
      {documents.isPending ? <Skeleton shape="block" className="h-24" /> : null}
      {documents.data && rows.length === 0 ? <p className="text-body text-fg-subtle">Aucun document classé sur ce bail.</p> : null}
      <div>
        {shown.map((document) => (
          <ListRow
            key={document.id}
            icon={FileText}
            title={document.file.name}
            caption={`Ajouté le ${formatDay(document.created_at.slice(0, 10))}`}
            trailing={shared.has(document.file.id) ? <Badge tone="info">Partagé</Badge> : null}
          />
        ))}
      </div>
    </SectionCard>
  );
}
