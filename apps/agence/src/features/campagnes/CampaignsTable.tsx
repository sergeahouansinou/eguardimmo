"use client";

import { formatDateTime, statusLabels, useCampaignsConfig } from "@eguardimmo/messagerie";
import type { ApiCampaignStatus } from "@eguardimmo/messagerie";
import { Badge, IconButton, Menu, MenuContent, MenuItem, MenuTrigger, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, Tooltip } from "@eguardimmo/ui";
import type { BadgeTone, Selection } from "@eguardimmo/ui";
import { BarChart3, Ellipsis, PenLine } from "lucide-react";
import { plural } from "@/features/portefeuille/labels";
import type { CampaignFilters } from "./listFilters";
import type { CampaignLine } from "./listSource";

export const CAMPAIGN_COLUMNS = [
  { value: "subject", label: "Campagne", locked: true },
  { value: "recipients", label: "Destinataires" },
  { value: "sending", label: "Envoi" },
  { value: "read", label: "Lus" },
  { value: "status", label: "État" },
];

const TONES: Record<ApiCampaignStatus, BadgeTone> = { draft: "neutral", scheduled: "info", sending: "warning", sent: "success", cancelled: "neutral" };

export function targetText(line: CampaignLine): string {
  if (line.audience === "mandants") return "Tous les mandants";
  return line.buildingNames.length > 0 ? line.buildingNames.join(", ") : "Tous les locataires";
}

export function recipientCountOf(line: CampaignLine): number | null {
  if (line.status === "draft" || line.status === "scheduled") return line.estimatedRecipientCount;
  return line.recipientCount;
}

function recipientsText(line: CampaignLine): string {
  const total = recipientCountOf(line);
  if (total === null) return "—";
  return line.audience === "mandants" ? plural(total, "mandant", "mandants") : plural(total, "locataire", "locataires");
}

function sendingText(line: CampaignLine): string {
  const when = line.sentAt ?? line.sendingStartedAt ?? line.scheduledAt;
  return when === null ? "—" : formatDateTime(when);
}

const readText = (line: CampaignLine): string =>
  line.status === "sent" || line.status === "sending" ? `${String(line.metrics.read)} sur ${String(line.metrics.sent)}` : "—";

export function CampaignState({ line }: { line: CampaignLine }) {
  const failed = line.status === "sent" && line.failedCount > 0;
  return (
    <Badge tone={failed ? "warning" : TONES[line.status]}>
      {failed ? `${statusLabels.sent}, ${plural(line.failedCount, "échec", "échecs")}` : statusLabels[line.status]}
    </Badge>
  );
}

export interface CampaignsTableProps {
  rows: readonly CampaignLine[];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<CampaignFilters, "sort" | "direction">;
  onSort: (column: "subject" | "status") => void;
}

export function CampaignsTable({ rows, visible, selection, sort, onSort }: CampaignsTableProps) {
  const { routes, Link, navigate } = useCampaignsConfig();
  const shows = (column: string) => visible.includes(column);
  const header = (column: "subject" | "status", label: string) => (
    <SortHeaderCell sort={sort.sort === column ? sort.direction : null} onSort={() => { onSort(column); }}>
      {label}
    </SortHeaderCell>
  );

  return (
    <Table density="list" scrollLabel="Liste des campagnes, défilement horizontal" aria-label="Campagnes">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          {header("subject", "Campagne")}
          {shows("recipients") ? <TableHeaderCell>Destinataires</TableHeaderCell> : null}
          {shows("sending") ? <TableHeaderCell>Envoi</TableHeaderCell> : null}
          {shows("read") ? <TableHeaderCell>Lus</TableHeaderCell> : null}
          {shows("status") ? header("status", "État") : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const draft = row.status === "draft";
          const href = draft ? routes.edit(row.id) : routes.detail(row.id);
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner la campagne ${row.subject}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              <TableCell strong>
                <Link href={href} className="block min-w-40 hover:underline">{row.subject}</Link>
                <span className="block text-caption font-normal text-fg-subtle">{targetText(row)}</span>
              </TableCell>
              {shows("recipients") ? <TableCell>{recipientsText(row)}</TableCell> : null}
              {shows("sending") ? <TableCell><span className="whitespace-nowrap">{sendingText(row)}</span></TableCell> : null}
              {shows("read") ? <TableCell>{readText(row)}</TableCell> : null}
              {shows("status") ? <TableCell><CampaignState line={row} /></TableCell> : null}
              <TableCell>
                <Menu>
                  <Tooltip content="Plus d’actions">
                    <MenuTrigger asChild>
                      <IconButton label={`Plus d’actions pour ${row.subject}`} icon={Ellipsis} />
                    </MenuTrigger>
                  </Tooltip>
                  <MenuContent>
                    <MenuItem icon={draft ? PenLine : BarChart3} onSelect={() => { navigate(href); }}>
                      {draft ? "Reprendre le brouillon" : "Voir le suivi"}
                    </MenuItem>
                    {draft ? (
                      <MenuItem icon={BarChart3} onSelect={() => { navigate(routes.detail(row.id)); }}>
                        Voir la fiche
                      </MenuItem>
                    ) : null}
                  </MenuContent>
                </Menu>
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
