"use client";

import { noticeStatusBadge, reasonLabel, tenantNameOf, tenantRequestsPaths, useLeases, useNoticeRequests, useTenants } from "@eguardimmo/gestion";
import { Alert, Badge, Button, Skeleton, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import Link from "next/link";
import { useState } from "react";
import { formatDay } from "@/lib/dates";

export function ArchivedRequests({ status, leaseId }: { status: "withdrawn" | "closed"; leaseId: string | null }) {
  const [cursors, setCursors] = useState<readonly string[]>([]);
  const query = useNoticeRequests({ cursor: cursors.at(-1) ?? null, status, leaseId });
  const leases = useLeases();
  const tenants = useTenants();

  if (query.isError) return <Alert tone="danger" title="Impossible de charger les demandes de congé">Rechargez la page. Si le problème persiste, contactez le support.</Alert>;
  if (query.data === undefined) return <Skeleton shape="block" className="h-32" />;
  const { items, nextCursor } = query.data;
  if (items.length === 0) return <p className="px-4 py-3 text-body text-fg-subtle">Aucune demande ne correspond à ces filtres.</p>;

  const tenantOf = (partyId: string) => {
    const tenant = tenants.data?.find((entry) => entry.id === partyId);
    return tenant ? tenantNameOf(tenant) : "Locataire";
  };

  return (
    <>
      <Table density="list" scrollLabel="Demandes de congé, défilement horizontal" aria-label="Demandes de congé">
        <TableHead>
          <TableRow>
            <TableHeaderCell>Locataire</TableHeaderCell>
            <TableHeaderCell>Bail</TableHeaderCell>
            <TableHeaderCell>Motif</TableHeaderCell>
            <TableHeaderCell>Départ souhaité</TableHeaderCell>
            <TableHeaderCell>Déposée le</TableHeaderCell>
            <TableHeaderCell>État</TableHeaderCell>
          </TableRow>
        </TableHead>
        <TableBody>
          {items.map((notice) => {
            const badge = noticeStatusBadge[notice.status];
            return (
              <TableRow key={notice.id}>
                <TableCell strong>
                  <Link href={tenantRequestsPaths.notice(notice.id)} className="hover:underline">{tenantOf(notice.partyId)}</Link>
                </TableCell>
                <TableCell>{leases.data?.find((lease) => lease.id === notice.leaseId)?.reference ?? "—"}</TableCell>
                <TableCell>{reasonLabel(notice.reasonKey)}</TableCell>
                <TableCell>{formatDay(notice.requestedDepartureOn)}</TableCell>
                <TableCell>{formatDay(notice.createdAt.slice(0, 10))}</TableCell>
                <TableCell><Badge tone={badge.tone}>{badge.label}</Badge></TableCell>
              </TableRow>
            );
          })}
        </TableBody>
      </Table>
      {cursors.length > 0 || nextCursor !== null ? (
        <nav aria-label="Pagination des demandes de congé" className="flex justify-end gap-2 px-4 py-2">
          <Button variant="secondary" size="sm" disabled={cursors.length === 0} onClick={() => { setCursors((current) => current.slice(0, -1)); }}>Précédent</Button>
          <Button variant="secondary" size="sm" disabled={nextCursor === null} onClick={() => { if (nextCursor !== null) setCursors((current) => [...current, nextCursor]); }}>Suivant</Button>
        </nav>
      ) : null}
    </>
  );
}
