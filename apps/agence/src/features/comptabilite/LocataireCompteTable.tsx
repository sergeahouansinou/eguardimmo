import { Badge, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import Link from "next/link";
import { formatMoney } from "@/features/org/format";
import type { Money } from "@/features/org/schemas";
import { formatDate } from "@/features/shared/dates";
import { JOURNAL_LABELS } from "./labels";
import type { Ledger, LedgerGroup, LedgerLine } from "./ledgerSchemas";
import { balanceText, sideLetter } from "./ledgerView";
import { entryHref } from "./paths";

const amountOrBlank = (money: Money): string => (money.amount === 0 ? "" : formatMoney(money));

export function LocataireCompteTable({
  group,
  lines,
  columns,
  normalSide,
  to,
}: {
  group: LedgerGroup;
  lines: readonly LedgerLine[];
  columns: readonly string[];
  normalSide: Ledger["account"]["normalSide"];
  to: string;
}) {
  const name = group.party?.name ?? "Écritures sans tiers";
  const shown = (column: string) => columns.includes(column);
  const owedClass = (balance: Money) => (sideLetter(balance, normalSide) === "D" ? "text-fg-danger" : undefined);

  return (
    <Table density="list" aria-label={`Grand livre, ${name}`} scrollLabel="Mouvements du compte, défilement horizontal">
      <TableHead>
        <TableRow>
          <TableHeaderCell>Date</TableHeaderCell>
          {shown("journal") ? <TableHeaderCell>Journal</TableHeaderCell> : null}
          {shown("reference") ? <TableHeaderCell>Pièce</TableHeaderCell> : null}
          <TableHeaderCell>Libellé</TableHeaderCell>
          {shown("debit") ? <TableHeaderCell numeric>Débit</TableHeaderCell> : null}
          {shown("credit") ? <TableHeaderCell numeric>Crédit</TableHeaderCell> : null}
          {shown("balance") ? <TableHeaderCell numeric>Solde</TableHeaderCell> : null}
          {shown("match") ? <TableHeaderCell>Lettrage</TableHeaderCell> : null}
        </TableRow>
      </TableHead>
      <TableBody>
        {group.opening.amount === 0 ? null : (
          <TableRow>
            <TableCell />
            {shown("journal") ? <TableCell /> : null}
            {shown("reference") ? <TableCell /> : null}
            <TableCell>Solde à l’ouverture de la période</TableCell>
            {shown("debit") ? <TableCell /> : null}
            {shown("credit") ? <TableCell /> : null}
            {shown("balance") ? <TableCell numeric>{balanceText(group.opening, normalSide)}</TableCell> : null}
            {shown("match") ? <TableCell /> : null}
          </TableRow>
        )}
        {lines.map((line) => (
          <TableRow key={line.id}>
            <TableCell>{formatDate(line.date)}</TableCell>
            {shown("journal") ? <TableCell>{JOURNAL_LABELS[line.journal]}</TableCell> : null}
            {shown("reference") ? (
              <TableCell>
                <Link href={entryHref(line.entryId)} className="text-action-on-subtle underline underline-offset-2">
                  {line.reference}
                  <span className="sr-only">, {line.label}</span>
                </Link>
              </TableCell>
            ) : null}
            <TableCell>{line.label}</TableCell>
            {shown("debit") ? <TableCell numeric>{amountOrBlank(line.debit)}</TableCell> : null}
            {shown("credit") ? <TableCell numeric>{amountOrBlank(line.credit)}</TableCell> : null}
            {shown("balance") ? (
              <TableCell numeric className={owedClass(line.balance)}>
                {balanceText(line.balance, normalSide)}
              </TableCell>
            ) : null}
            {shown("match") ? <TableCell>{line.match === null ? null : <Badge>{line.match.code}</Badge>}</TableCell> : null}
          </TableRow>
        ))}
        <TableRow total>
          <TableCell />
          {shown("journal") ? <TableCell /> : null}
          {shown("reference") ? <TableCell /> : null}
          <TableCell>{`Solde au ${formatDate(to)}`}</TableCell>
          {shown("debit") ? <TableCell numeric>{formatMoney(group.debit)}</TableCell> : null}
          {shown("credit") ? <TableCell numeric>{formatMoney(group.credit)}</TableCell> : null}
          {shown("balance") ? (
            <TableCell numeric className={owedClass(group.closing)}>
              {balanceText(group.closing, normalSide)}
            </TableCell>
          ) : null}
          {shown("match") ? <TableCell /> : null}
        </TableRow>
      </TableBody>
    </Table>
  );
}
