"use client";

import { Alert, Badge, Button, Icon, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import { Banknote, Download, FileText } from "lucide-react";
import { useState } from "react";
import { ListRow } from "@/components/ui/ListRow";
import { PAYOUT_STATUS_TEXT, addressText, amountText, documentCaption, documentTitle, payoutCaption, payoutTitle, tenantsText, unitDescription } from "../api/reportingFormat";
import { useReporting } from "../api/reportingQueries";
import type { MandantOverview, ReportingDocument, ReportingPayout } from "../api/reportingSchemas";

function saveBlob(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement("a");
  anchor.href = url;
  anchor.download = filename;
  document.body.append(anchor);
  anchor.click();
  anchor.remove();
  URL.revokeObjectURL(url);
}

export function useDocumentDownload() {
  const { source } = useReporting();
  const [failure, setFailure] = useState<string>();
  const download = async (item: ReportingDocument) => {
    if (source === null) return;
    setFailure(undefined);
    try {
      saveBlob(await source.documentFile(item), item.kind === "management_report" ? `${item.name}.pdf` : item.name);
    } catch (error: unknown) {
      setFailure(error instanceof Error ? error.message : "Le téléchargement a échoué.");
    }
  };
  return { download, failure };
}

export function ReportingDocumentList({ documents, limit }: { documents: readonly ReportingDocument[]; limit?: number }) {
  const { download, failure } = useDocumentDownload();
  if (documents.length === 0) return <p className="text-caption text-fg-subtle">Aucun document.</p>;
  return (
    <>
      {failure ? <Alert tone="danger" title="Téléchargement impossible">{failure}</Alert> : null}
      {documents.slice(0, limit).map((item) => (
        <ListRow
          key={item.file_id ?? item.report_id ?? item.name}
          icon={FileText}
          title={documentTitle(item)}
          caption={documentCaption(item)}
          trailing={
            item.file_id === null && item.report_id === null ? null : (
              <Button variant="link" size="sm" aria-label={`Télécharger ${documentTitle(item)}`} onClick={() => { void download(item); }}>
                <Icon icon={Download} />
                Télécharger
              </Button>
            )
          }
        />
      ))}
    </>
  );
}

export function PayoutList({ payouts, limit }: { payouts: readonly ReportingPayout[]; limit?: number }) {
  if (payouts.length === 0) return <p className="text-caption text-fg-subtle">Aucun reversement.</p>;
  return (
    <>
      {payouts.slice(0, limit).map((payout) => (
        <ListRow
          key={payout.id}
          icon={Banknote}
          title={payoutTitle(payout)}
          caption={payoutCaption(payout)}
          trailing={
            <span className="flex flex-wrap items-center justify-end gap-2">
              {payout.status === "paid" ? null : <Badge tone={PAYOUT_STATUS_TEXT[payout.status].tone}>{PAYOUT_STATUS_TEXT[payout.status].label}</Badge>}
              <strong className="tabular-nums text-fg">{amountText(payout.net)}</strong>
            </span>
          }
        />
      ))}
    </>
  );
}

type Letting = MandantOverview["units"][number];

export interface LettingsTableProps {
  lettings: readonly (Omit<Letting, "mandate" | "collected"> & Partial<Pick<Letting, "collected">>)[];
  label: string;
  collectedLabel?: string;
}

export function LettingsTable({ lettings, label, collectedLabel }: LettingsTableProps) {
  if (lettings.length === 0) return <p className="text-caption text-fg-subtle">Aucun lot sous mandat.</p>;
  const collected = collectedLabel !== undefined;
  return (
    <Table scrollLabel={`${label}, défilement horizontal`} aria-label={label}>
      <TableHead>
        <TableRow>
          <TableHeaderCell>Lot</TableHeaderCell>
          {collected ? null : <TableHeaderCell>Adresse</TableHeaderCell>}
          <TableHeaderCell>Locataire</TableHeaderCell>
          <TableHeaderCell numeric>Loyer charges comprises</TableHeaderCell>
          {collected ? <TableHeaderCell numeric>{collectedLabel}</TableHeaderCell> : null}
          {collected ? <TableHeaderCell>État</TableHeaderCell> : null}
        </TableRow>
      </TableHead>
      <TableBody>
        {lettings.map((letting) => (
          <TableRow key={letting.unit.id}>
            <TableCell strong>
              {letting.unit.reference}
              <span className="block text-caption font-normal text-fg-subtle">{unitDescription(letting.unit)}</span>
            </TableCell>
            {collected ? null : <TableCell>{addressText(letting.unit.address)}</TableCell>}
            <TableCell>{tenantsText(letting.tenants)}</TableCell>
            <TableCell numeric>{letting.rent_total === null ? "—" : amountText(letting.rent_total)}</TableCell>
            {collected ? <TableCell numeric>{letting.collected ? amountText(letting.collected) : "—"}</TableCell> : null}
            {collected ? (
              <TableCell>
                {letting.debt !== null ? (
                  <Badge tone="danger">{`Impayé, ${String(letting.debt.days_late)} ${letting.debt.days_late > 1 ? "jours" : "jour"}`}</Badge>
                ) : letting.state === "vacant" ? (
                  <Badge tone="neutral">Vacant</Badge>
                ) : (
                  <Badge tone="success">À jour</Badge>
                )}
              </TableCell>
            ) : null}
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
