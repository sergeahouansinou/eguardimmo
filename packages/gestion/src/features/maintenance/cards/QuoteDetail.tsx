import { Alert, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { DescriptionList, LedgerLines } from '../../locataires/kit';
import { formatQuantity, formatRate } from '../amounts';
import { moneyText } from '../labels';
import type { Approval, InterventionDetail, Quote } from '../model';
import { ceilingExcess, isAwaitingDecision, responseHours } from '../quoteView';

export function QuoteDetail({ quote, intervention, approval }: { quote: Quote; intervention: InterventionDetail; approval: Approval | undefined }) {
  const currency = quote.totalNet.currency;
  const ceiling = approval?.ceilingAmount ?? intervention.ceilingAmount;
  const excess = isAwaitingDecision(quote) ? ceilingExcess(quote.totalGross, ceiling) : null;
  const recipient = intervention.mandant?.name;
  const recipientItems = [
    ...(recipient ? [{ term: 'Destinataire', detail: recipient }] : []),
    ...(approval ? [{ term: 'Réponse sous', detail: `${String(responseHours(approval))} h` }] : []),
  ];
  return (
    <div className="flex flex-col gap-2">
      {excess && ceiling ? (
        <Alert tone="warning" title={`${moneyText(quote.totalGross)} dépassent de ${moneyText(excess)} le plafond du mandat`}>
          {`Le mandat fixe à ${moneyText(ceiling)} le montant des travaux engageables sans accord.`}
        </Alert>
      ) : null}
      <h4 className="text-body-strong text-fg">Détail du devis</h4>
      <Table aria-label={`Détail du devis ${quote.reference}`} scrollLabel={`Détail du devis ${quote.reference}, défilement horizontal`}>
        <TableHead>
          <TableRow>
            <TableHeaderCell>Désignation</TableHeaderCell>
            <TableHeaderCell numeric>Quantité</TableHeaderCell>
            <TableHeaderCell numeric>Prix unitaire HT</TableHeaderCell>
            <TableHeaderCell numeric>TVA</TableHeaderCell>
            <TableHeaderCell numeric>Total HT</TableHeaderCell>
          </TableRow>
        </TableHead>
        <TableBody>
          {quote.lines.map((line) => (
            <TableRow key={line.position}>
              <TableCell strong className="whitespace-normal">{line.label}</TableCell>
              <TableCell numeric>{`${formatQuantity(line.quantityMilli)}${line.unit ? ` ${line.unit}` : ''}`}</TableCell>
              <TableCell numeric>{moneyText({ amount: line.unitPrice, currency })}</TableCell>
              <TableCell numeric>{formatRate(line.taxRatePcm)}</TableCell>
              <TableCell numeric>{moneyText({ amount: line.netAmount, currency })}</TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
      <LedgerLines
        lines={[
          { label: 'Total HT', value: moneyText(quote.totalNet) },
          { label: 'TVA', value: moneyText(quote.totalTax) },
        ]}
        total={{ label: 'Total TTC', value: moneyText(quote.totalGross) }}
      />
      {recipientItems.length > 0 ? <DescriptionList termWidth="110px" items={recipientItems} /> : null}
    </div>
  );
}
