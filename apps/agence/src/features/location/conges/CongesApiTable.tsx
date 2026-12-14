"use client";

import { bauxPaths, tenantRequestsPaths } from "@eguardimmo/gestion";
import { Avatar, Badge, Icon, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { Building2, CalendarPlus, ClipboardCheck, FileText, LogOut, MailCheck, User } from "lucide-react";
import Link from "next/link";
import { RowMenu } from "@/components/ui/RowMenu";
import type { RowMenuItem } from "@/components/ui/RowMenu";
import { nextSort } from "@/features/portefeuille/api/listState";
import { dayText } from "@/features/portefeuille/api/reportingFormat";
import { initialsOf } from "@/lib/text";
import { names, streetText } from "../api/format";
import type { NoticeRow } from "../api/schemas";
import type { NoticeFilters } from "./congesFilters";
import { NOTICE_STATE_TEXT, durationText, inspectionText, reasonText } from "./congesView";

export const NOTICE_COLUMNS = [
  { value: "tenant", label: "Locataire", locked: true },
  { value: "property", label: "Bien" },
  { value: "lease", label: "Bail" },
  { value: "received", label: "Reçu le" },
  { value: "duration", label: "Préavis" },
  { value: "reason", label: "Motif" },
  { value: "departure", label: "Départ" },
  { value: "inspection", label: "État des lieux" },
  { value: "state", label: "État" },
];

export const DEFAULT_NOTICE_COLUMNS = ["tenant", "property", "received", "duration", "departure", "inspection", "state"];

export interface CongesApiTableProps {
  rows: readonly NoticeRow[];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<NoticeFilters, "sort" | "direction">;
  onSort: (sort: Pick<NoticeFilters, "sort" | "direction">) => void;
  todayIso: string;
  lateIds: ReadonlySet<string>;
  onAcknowledge: (requestId: string) => void;
}

function rowItems(row: NoticeRow, onAcknowledge: (requestId: string) => void): RowMenuItem[] {
  const requestId = row.notice_request_id;
  const tenant = row.tenants[0];
  return [
    ...(requestId === null ? [] : [{ id: "request", label: "Ouvrir la demande", icon: FileText, href: tenantRequestsPaths.notice(requestId) }]),
    ...(requestId !== null && row.state === "to_validate" ? [{ id: "ack", label: "Accuser réception", icon: MailCheck, onSelect: () => { onAcknowledge(requestId); } }] : []),
    { id: "lease", label: "Ouvrir le bail", icon: FileText, href: bauxPaths.detail(row.lease.id) },
    { id: "exit", label: "Préavis et sortie", icon: LogOut, href: bauxPaths.exit(row.lease.id) },
    row.exit_inspection === null
      ? { id: "plan", label: "Planifier l’état des lieux de sortie", icon: CalendarPlus, href: tenantRequestsPaths.inspectionNew(row.lease.id) }
      : { id: "inspection", label: "Voir l’état des lieux de sortie", icon: ClipboardCheck, href: tenantRequestsPaths.inspection(row.exit_inspection.id) },
    ...(tenant === undefined ? [] : [{ id: "tenant", label: "Ouvrir la fiche du locataire", icon: User, href: `/locataires/${tenant.id}` }]),
  ];
}

export function CongesApiTable({ rows, visible, selection, sort, onSort, todayIso, lateIds, onAcknowledge }: CongesApiTableProps) {
  const shows = (column: string) => column === "tenant" || visible.includes(column);
  const sortable = (column: NoticeFilters["sort"]) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });

  return (
    <Table density="list" scrollLabel="Liste des demandes de congé, défilement horizontal" aria-label="Demandes de congé">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell {...sortable("tenant")}>Locataire</SortHeaderCell>
          {shows("property") ? <TableHeaderCell>Bien</TableHeaderCell> : null}
          {shows("lease") ? <TableHeaderCell>Bail</TableHeaderCell> : null}
          {shows("received") ? <SortHeaderCell {...sortable("received")}>Reçu le</SortHeaderCell> : null}
          {shows("duration") ? <TableHeaderCell>Préavis</TableHeaderCell> : null}
          {shows("reason") ? <TableHeaderCell>Motif</TableHeaderCell> : null}
          {shows("departure") ? <SortHeaderCell {...sortable("departure")}>Départ</SortHeaderCell> : null}
          {shows("inspection") ? <TableHeaderCell>État des lieux</TableHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const tenant = names(row.tenants);
          const pill = NOTICE_STATE_TEXT[row.state];
          const href = row.notice_request_id === null ? bauxPaths.detail(row.lease.id) : tenantRequestsPaths.notice(row.notice_request_id);
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner le congé de ${tenant}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              <TableCell strong>
                <span className="flex items-center gap-3">
                  <Avatar initials={initialsOf(tenant)} size="md" />
                  <span className="min-w-0">
                    <Link href={href} className="hover:underline">{tenant}</Link>
                    <span className="block text-caption font-normal text-fg-subtle">{row.unit?.reference ?? "Aucun lot"}</span>
                  </span>
                </span>
              </TableCell>
              {shows("property") ? (
                <TableCell>
                  {row.unit === null ? (
                    "—"
                  ) : (
                    <span className="flex items-center gap-3">
                      <span aria-hidden="true" className="flex size-10 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle"><Icon icon={Building2} /></span>
                      <span className="min-w-0">
                        <Link href={`/biens/${row.unit.id}`} className="hover:underline">{row.unit.reference}</Link>
                        <span className="block text-caption text-fg-subtle">{streetText(row.unit)}</span>
                      </span>
                    </span>
                  )}
                </TableCell>
              ) : null}
              {shows("lease") ? <TableCell><Link href={bauxPaths.detail(row.lease.id)} className="whitespace-nowrap hover:underline">{row.lease.reference}</Link></TableCell> : null}
              {shows("received") ? <TableCell>{dayText(row.received_on)}</TableCell> : null}
              {shows("duration") ? <TableCell>{durationText(row)}</TableCell> : null}
              {shows("reason") ? <TableCell>{reasonText(row)}</TableCell> : null}
              {shows("departure") ? <TableCell>{dayText(row.departure_on)}</TableCell> : null}
              {shows("inspection") ? <TableCell>{inspectionText(row, todayIso)}</TableCell> : null}
              {shows("state") ? (
                <TableCell>
                  <span className="flex flex-wrap gap-1">
                    <Badge tone={pill.tone}>{pill.label}</Badge>
                    {row.notice_request_id !== null && lateIds.has(row.notice_request_id) ? <Badge tone="danger">En retard</Badge> : null}
                  </span>
                </TableCell>
              ) : null}
              <TableCell>
                <RowMenu label={`Plus d’actions pour le congé de ${tenant}`} items={rowItems(row, onAcknowledge)} />
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
