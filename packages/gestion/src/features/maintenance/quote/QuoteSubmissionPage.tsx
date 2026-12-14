'use client';

import { Alert, Badge, Button, Card, CardHeader, CardTitle, EmptyState, Icon, PageHeader, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { Download, FileText, Send } from 'lucide-react';
import { useState } from 'react';
import { formatMoney } from '../../../format/money';
import { OverviewError } from '../../finances/overview/OverviewError';
import { useOverview } from '../../finances/overview/useOverview';
import { saveBlob } from '../../finances/rent/download';
import { ListLoading, errorMessage, useGestionNavigation, useNotify } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { ConfirmAction } from '../../orgapi/ConfirmAction';
import { MAINTENANCE_ROOT, useFileDownload, useMaintenanceMutation, useMaintenancePermissions } from '../hooks';
import { quoteBadge, responsibilityLabel } from '../labels';
import { MaintenanceGate } from '../MaintenanceGate';
import { maintenancePaths } from '../paths';
import { useMaintenanceSource } from '../source';
import type { QuoteSubmission } from './submissionSchema';

const money = (value: { amount: number; currency: Parameters<typeof formatMoney>[1] }): string => formatMoney(value.amount, value.currency);
const quantityText = (milli: number, unit: string | null): string => [(milli / 1000).toLocaleString('fr-FR', { maximumFractionDigits: 3 }), unit].filter(Boolean).join(' ');

export function QuoteSubmissionPage({ quoteId }: { quoteId: string }) {
  return (
    <MaintenanceGate>
      <QuoteSubmissionLoader key={quoteId} quoteId={quoteId} />
    </MaintenanceGate>
  );
}

function QuoteSubmissionLoader({ quoteId }: { quoteId: string }) {
  const { Link } = useGestionNavigation();
  const source = useMaintenanceSource();
  const query = useOverview([...MAINTENANCE_ROOT, 'quote-submission', quoteId], () => source.quoteSubmission(quoteId));

  if (query.data) return <QuoteSubmissionView data={query.data} />;
  return (
    <>
      <PageHeader Link={Link} breadcrumb={[{ label: 'Interventions', href: maintenancePaths.interventions }, { label: 'Devis' }]} title="Devis" />
      {query.error ? <OverviewError title="Impossible de charger le devis" error={query.error} onRetry={query.retry} /> : <ListLoading label="Chargement du devis" />}
      {query.error ? <EmptyState icon={FileText} title="Devis indisponible" description="Retrouvez-le dans la liste des devis." /> : null}
      {query.error ? <Link href={maintenancePaths.quotes} className="text-action-on-subtle underline underline-offset-2">Voir tous les devis</Link> : null}
    </>
  );
}

function subtitleOf({ quote, supplier, mandant, ceiling, approval }: QuoteSubmission): string {
  const from = `Devis de ${supplier?.name ?? 'prestataire non renseigné'} du ${formatDateFr(quote.issued_on)}`;
  const who = mandant?.name ?? 'le mandant';
  if (quote.status === 'submitted') return `${from}, soumis à ${who}${approval ? `, réponse attendue avant le ${formatDateFr(approval.decide_before)}` : ''}.`;
  if (quote.status !== 'received') return `${from}.`;
  return ceiling.requires_approval ? `${from}, à faire valider par ${who} avant toute intervention.` : `${from}. L’accord du mandant n’est pas requis pour ce montant.`;
}

function QuoteSubmissionView({ data }: { data: QuoteSubmission }) {
  const { quote, intervention, mandate, mandant, supplier, ceiling } = data;
  const { Link } = useGestionNavigation();
  const notify = useNotify();
  const permissions = useMaintenancePermissions();
  const download = useFileDownload();
  const submit = useMaintenanceMutation((source, input: { id: string; quoteId: string }) => source.submitQuote(input.id, input.quoteId));
  const [confirming, setConfirming] = useState(false);
  const rates = new Set(quote.lines.map((line) => line.tax_rate_pcm));
  const [rate] = rates;
  const taxLabel = rates.size === 1 && rate !== undefined ? `TVA ${(rate / 1000).toLocaleString('fr-FR', { maximumFractionDigits: 3 })} %` : 'TVA';
  const badge = quote.status === 'received' ? { label: 'À soumettre', tone: 'warning' as const } : quoteBadge[quote.status];
  const title = [`Devis ${quote.reference}`, intervention.unit?.reference].filter(Boolean).join(', ');

  const fetchFile = async (fileId: string) => {
    try {
      saveBlob(await download.mutateAsync({ id: intervention.id, fileId }), `devis-${quote.reference.replace(/[^A-Za-z0-9._-]+/g, '-')}.pdf`);
    } catch (error) {
      notify({ title: 'Téléchargement impossible', description: errorMessage(error), tone: 'danger' });
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Interventions', href: maintenancePaths.interventions }, { label: intervention.title, href: maintenancePaths.intervention(intervention.id) }, { label: 'Devis' }]}
        title={<>{title}{' '}<Badge tone={badge.tone}>{badge.label}</Badge></>}
        subtitle={subtitleOf(data)}
        actions={
          <>
            {quote.file_id === null ? null : (
              <Button variant="ghost" loading={download.isPending} onClick={() => { if (quote.file_id !== null) void fetchFile(quote.file_id); }}>
                <Icon icon={Download} />
                Télécharger le PDF
              </Button>
            )}
            {quote.status === 'received' && permissions.write ? (
              <Button onClick={() => { setConfirming(true); }}>
                <Icon icon={Send} />
                Soumettre au mandant
              </Button>
            ) : null}
          </>
        }
      />
      {ceiling.amount && ceiling.exceeded_by ? (
        <Alert tone="warning" title={`${money(ceiling.committed_with_quote)} dépassent de ${money(ceiling.exceeded_by)} le plafond du mandat`}>
          {`Le mandat${mandate ? ` ${mandate.reference}` : ''} fixe à ${money(ceiling.amount)} le montant des travaux engageables sans accord.`}
          {ceiling.committed_with_quote.amount === quote.total_gross.amount ? '' : ' Ce total comprend les devis déjà acceptés sur cette intervention.'}
          {intervention.priority === 'urgent' && (quote.status === 'received' || quote.status === 'submitted') ? ' Une réponse rapide est demandée : l’intervention est urgente.' : ''}
        </Alert>
      ) : null}
      <div className="grid min-w-0 gap-3 lg:grid-cols-[minmax(0,1fr)_340px]">
        <Card role="region" aria-label="Détail du devis" className="min-w-0">
          <CardHeader>
            <CardTitle as="h2">Détail du devis</CardTitle>
          </CardHeader>
          <Table aria-label="Lignes du devis" scrollLabel="Lignes du devis, défilement horizontal">
            <TableHead>
              <TableRow>
                <TableHeaderCell>Désignation</TableHeaderCell>
                <TableHeaderCell numeric>Quantité</TableHeaderCell>
                <TableHeaderCell numeric>Prix unitaire HT</TableHeaderCell>
                <TableHeaderCell numeric>Total TTC</TableHeaderCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {quote.lines.map((line) => (
                <TableRow key={line.position}>
                  <TableCell strong>{line.label}</TableCell>
                  <TableCell numeric>{quantityText(line.quantity_milli, line.unit)}</TableCell>
                  <TableCell numeric>{money(line.unit_price)}</TableCell>
                  <TableCell numeric>{money(line.gross_amount)}</TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
          <dl className="flex flex-col gap-1 border-t border-line pt-2 text-body">
            <div className="flex justify-between gap-3"><dt className="text-fg-muted">Total HT</dt><dd className="tabular-nums">{money(quote.total_net)}</dd></div>
            <div className="flex justify-between gap-3"><dt className="text-fg-muted">{taxLabel}</dt><dd className="tabular-nums">{money(quote.total_tax)}</dd></div>
            <div className="flex justify-between gap-3 font-semibold"><dt>Total TTC</dt><dd className="tabular-nums">{money(quote.total_gross)}</dd></div>
          </dl>
        </Card>
        <aside className="flex min-w-0 flex-col gap-3">
          <Card role="region" aria-label="Soumission au mandant">
            <CardHeader>
              <CardTitle as="h2">Soumission au mandant</CardTitle>
            </CardHeader>
            <dl className="grid grid-cols-[110px_minmax(0,1fr)] gap-x-3 gap-y-2 text-body [overflow-wrap:anywhere]">
              <dt className="text-fg-subtle">Destinataire</dt><dd>{mandant?.name ?? '—'}</dd>
              <dt className="text-fg-subtle">Mandat</dt><dd>{mandate?.reference ?? '—'}</dd>
              <dt className="text-fg-subtle">Imputation</dt><dd>{intervention.responsibility === 'owner' ? 'Charges du propriétaire' : responsibilityLabel[intervention.responsibility]}</dd>
              <dt className="text-fg-subtle">Déduit du</dt><dd>{data.next_payout_on === null ? '—' : `Reversement du ${formatDateFr(data.next_payout_on)}`}</dd>
              <dt className="text-fg-subtle">Réponse sous</dt><dd>{`${String(data.response_deadline_hours)} h`}</dd>
            </dl>
          </Card>
          {quote.message === null || quote.message === '' ? null : (
            <Card role="region" aria-label="Message joint">
              <CardHeader>
                <CardTitle as="h2">Message joint</CardTitle>
              </CardHeader>
              <p className="text-body whitespace-pre-line text-fg-muted [overflow-wrap:anywhere]">{quote.message}</p>
            </Card>
          )}
        </aside>
      </div>
      <ConfirmAction
        open={confirming}
        title="Soumettre le devis au mandant"
        description={`${mandant?.name ?? 'Le mandant'} recevra le devis de ${supplier?.name ?? 'ce prestataire'} (${money(quote.total_gross)} TTC) et pourra l’accepter ou le refuser.`}
        confirmLabel="Soumettre le devis"
        failureTitle="Soumission impossible"
        run={async () => {
          await submit.mutateAsync({ id: intervention.id, quoteId: quote.id });
          notify({ title: 'Devis soumis au mandant', description: `${quote.reference} attend sa réponse.` });
        }}
        onClose={() => { setConfirming(false); }}
      />
    </>
  );
}
