"use client";

import { Alert, Badge, Button, Card, CardHeader, CardTitle, Spinner } from "@eguardimmo/ui";
import { formatDate } from "@/features/shared/dates";
import { formatMoney } from "@/features/shared/money";
import { billingErrorMessage } from "./errors";
import { invoiceStatusLabel } from "./format";
import { PortalButton } from "./PortalButton";
import type { PortalAccess } from "./PortalButton";
import type { useBillingInvoices } from "./queries";
import type { BillingInvoice } from "./schemas";

export function PaymentMethodCard({ portal, guard, navigate }: PortalAccess) {
  return (
    <Card role="region" aria-label="Moyens de paiement">
      <CardHeader>
        <CardTitle as="h2">Moyens de paiement</CardTitle>
        <Badge tone="neutral">Gérés par Stripe</Badge>
      </CardHeader>
      <p className="text-body text-fg-muted">Carte et mandat SEPA sont gérés par Stripe : eGuardImmo ne conserve aucune donnée bancaire.</p>
      <PortalButton portal={portal} guard={guard} navigate={navigate}>
        Gérer les moyens de paiement
      </PortalButton>
    </Card>
  );
}

function InvoiceRow({ invoice }: { invoice: BillingInvoice }) {
  const status = invoiceStatusLabel(invoice.status);
  return (
    <li className="flex flex-wrap items-center justify-between gap-2 py-2">
      <div className="flex min-w-0 flex-col">
        <span className="text-body-strong text-fg">{invoice.number ?? "Facture en préparation"}</span>
        <span className="text-caption text-fg-subtle">{`${formatDate(invoice.issuedAt)} · dont TVA ${formatMoney(invoice.tax.amount, invoice.tax.currency)}`}</span>
      </div>
      <div className="flex items-center gap-3">
        {status ? <Badge tone={invoice.status === "paid" ? "success" : "warning"}>{status}</Badge> : null}
        <span className="text-body-strong tabular-nums text-fg">{formatMoney(invoice.total.amount, invoice.total.currency)}</span>
        {invoice.pdfUrl ? (
          <Button asChild variant="link" size="sm">
            <a href={invoice.pdfUrl} target="_blank" rel="noopener noreferrer" aria-label={`PDF de la facture ${invoice.number ?? "en préparation"}`}>
              PDF
            </a>
          </Button>
        ) : null}
      </div>
    </li>
  );
}

export function InvoicesCard({ invoices }: { invoices: ReturnType<typeof useBillingInvoices> }) {
  return (
    <Card role="region" aria-label="Factures">
      <CardHeader>
        <CardTitle as="h2">Factures</CardTitle>
      </CardHeader>
      {invoices.isPending ? (
        <p role="status" className="flex items-center gap-2 text-body text-fg-muted">
          <Spinner decorative />
          Chargement des factures…
        </p>
      ) : null}
      {invoices.isError ? (
        <Alert tone="danger" title="Factures indisponibles">
          {`${billingErrorMessage(invoices.error)} Les factures restent consultables dans les e-mails envoyés par Stripe.`}
        </Alert>
      ) : null}
      {invoices.data?.length === 0 ? <p className="text-body text-fg-muted">Aucune facture pour le moment.</p> : null}
      {invoices.data && invoices.data.length > 0 ? (
        <ul className="flex flex-col divide-y divide-line">
          {invoices.data.map((invoice) => (
            <InvoiceRow key={invoice.id} invoice={invoice} />
          ))}
        </ul>
      ) : null}
    </Card>
  );
}
