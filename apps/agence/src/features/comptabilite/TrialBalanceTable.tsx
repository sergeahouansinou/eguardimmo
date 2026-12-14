import { Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { AccountBalance } from "./api/schemas";
import { amountOrBlank } from "./JournalTable";
import { balanceText } from "./ledgerView";

export function TrialBalanceTable({ accounts, currency }: { accounts: readonly AccountBalance[]; currency: string }) {
  const rows = accounts.flatMap((account) => {
    const movement = account.movements.find((candidate) => candidate.closing.currency === currency);
    return movement === undefined ? [] : [{ account, movement }];
  });
  if (rows.length === 0) return <p className="px-4 py-6 text-body text-fg-subtle">Aucun mouvement sur la période.</p>;
  return (
    <Table density="list" aria-label="Balance des comptes" scrollLabel="Tableau : balance des comptes">
      <TableHead>
        <TableRow>
          <TableHeaderCell>Compte</TableHeaderCell>
          <TableHeaderCell>Intitulé</TableHeaderCell>
          <TableHeaderCell numeric>Solde d’ouverture</TableHeaderCell>
          <TableHeaderCell numeric>Débit</TableHeaderCell>
          <TableHeaderCell numeric>Crédit</TableHeaderCell>
          <TableHeaderCell numeric>Solde de clôture</TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map(({ account, movement }) => (
          <TableRow key={account.id}>
            <TableCell>{account.code}</TableCell>
            <TableCell strong>{account.label}</TableCell>
            <TableCell numeric>{balanceText(movement.opening, account.normalSide)}</TableCell>
            <TableCell numeric>{amountOrBlank(movement.debit)}</TableCell>
            <TableCell numeric>{amountOrBlank(movement.credit)}</TableCell>
            <TableCell numeric>{balanceText(movement.closing, account.normalSide)}</TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
