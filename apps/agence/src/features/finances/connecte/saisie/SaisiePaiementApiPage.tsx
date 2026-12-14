"use client";

import { RentApiError, amountHint, bankingPaths, bankingPermissions, errorMessage, noticeAfterNavigation, parseMinorUnits, rentPaths, useGestionNavigation, useLeaseBalance, useLeaseChoices, useRecordPayment } from "@eguardimmo/gestion";
import type { PaymentInput, PaymentMethod } from "@eguardimmo/gestion";
import { Alert, Button, Card, CardTitle, Icon, PageHeader, Select, TextField, Textarea } from "@eguardimmo/ui";
import { GitCompare, Upload } from "lucide-react";
import Link from "next/link";
import { useRef, useState } from "react";
import { FactBar } from "@/components/ui/FactBar";
import { agenceRoutes } from "@/espace/routes";
import { OrgApiError } from "@/features/org/errors";
import { localToday, useDebounced } from "@/features/portefeuille/api/listState";
import { FormStepper, StepAnchor } from "@/features/portefeuille/shared/FormStepper";
import { currencySymbol } from "@/lib/currency";
import { formatDay } from "@/lib/dates";
import { ENDPOINTS, useFinanceSession, useOverview } from "../queries";
import type { Money } from "../schemas";
import { amount as money } from "../shared";
import { allocationLines, matchingPreview } from "./preview";
import { SaisieAside } from "./SaisieAside";

const METHODS: readonly { value: PaymentMethod; label: string }[] = [
  { value: "transfer", label: "Virement" },
  { value: "cheque", label: "Chèque" },
  { value: "cash", label: "Espèces" },
  { value: "direct_debit", label: "Prélèvement" },
];

const BREADCRUMB = [{ label: "Encaissements", href: agenceRoutes.encaissements }, { label: "Saisir un paiement" }];

type Field = "leaseId" | "amount" | "receivedOn" | "reference" | "note";
const API_FIELD: Readonly<Record<string, Field>> = { lease_id: "leaseId", amount: "amount", received_on: "receivedOn", reference: "reference", note: "note" };

export function SaisiePaiementApiPage() {
  const { search, push } = useGestionNavigation();
  const { role } = useFinanceSession();
  const choices = useLeaseChoices();
  const record = useRecordPayment();
  const today = localToday();
  const [leaseId, setLeaseId] = useState(search.get("bail") ?? "");
  const [amount, setAmount] = useState("");
  const [method, setMethod] = useState<PaymentMethod>("transfer");
  const [receivedOn, setReceivedOn] = useState(today);
  const [reference, setReference] = useState("");
  const [note, setNote] = useState("");
  const [errors, setErrors] = useState<Partial<Record<Field, string>>>({});
  const [failure, setFailure] = useState<string | null>(null);
  const attempt = useRef<{ signature: string; key: string } | null>(null);

  const balance = useLeaseBalance(leaseId === "" ? null : leaseId);
  const currency = balance.data?.balance.currency ?? "EUR";
  const blocked = leaseId !== "" && (balance.isPending || balance.isError);

  const parsed = balance.data === undefined ? null : parseMinorUnits(amount, currency);
  const minor = parsed !== null && parsed > 0 ? parsed : null;
  const previewAmount = useDebounced(minor === null ? "" : String(minor));
  const validDay = receivedOn !== "" && receivedOn <= today;
  const simulation = useOverview(ENDPOINTS.preview, { lease: leaseId, amount: previewAmount || undefined, received_on: validDay ? receivedOn : undefined }, leaseId !== "");
  const preview = matchingPreview(simulation.stale ? undefined : simulation.data, leaseId, minor);
  const lines = preview === null ? [] : allocationLines(preview);
  const unavailable = simulation.error instanceof OrgApiError ? simulation.error.message : null;
  const filled = [leaseId !== "", amount.trim() !== "", receivedOn !== ""].filter(Boolean).length;
  const banking = bankingPermissions(role).available;

  const clear = (field: Field) => { setErrors((current) => ({ ...current, [field]: undefined })); };

  const idempotencyKey = (signature: string): string => {
    if (attempt.current?.signature !== signature) attempt.current = { signature, key: globalThis.crypto.randomUUID() };
    return attempt.current.key;
  };

  const submit = async () => {
    const next: Partial<Record<Field, string>> = {};
    const units = parseMinorUnits(amount, currency);
    if (leaseId === "") next.leaseId = "Choisissez le locataire concerné.";
    if (units === null || units <= 0) next.amount = `Indiquez un montant strictement positif. ${amountHint(currency)}.`;
    if (!validDay) next.receivedOn = "Indiquez une date de réception, au plus tard aujourd’hui.";
    setErrors(next);
    setFailure(null);
    if (Object.keys(next).length > 0) return;
    const input: PaymentInput = { leaseId, amount, currency, method, receivedOn, reference, note, idempotencyKey: idempotencyKey(JSON.stringify([leaseId, amount, currency, method, receivedOn, reference, note])) };
    try {
      const payment = await record.mutateAsync(input);
      const advance: Money | null = payment.advance;
      noticeAfterNavigation({
        title: payment.replayed === true ? "Paiement déjà enregistré" : "Paiement enregistré",
        description: `${money(payment.amount)} reçus le ${formatDay(payment.receivedOn)}.${advance !== null && advance.amount > 0 ? ` ${money(advance)} sont conservés en avance sur le bail.` : ""}`,
      });
      push(`${rentPaths.payments}?bail=${encodeURIComponent(payment.leaseId)}`);
    } catch (error: unknown) {
      if (error instanceof RentApiError && error.kind === "invalid") {
        const mapped = Object.keys(error.fieldErrors).flatMap((key) => (API_FIELD[key] ? [API_FIELD[key]] : []));
        if (mapped.length > 0) setErrors(Object.fromEntries(mapped.map((field) => [field, error.message])));
      }
      setFailure(errorMessage(error));
    }
  };

  return (
    <>
      <PageHeader Link={Link} breadcrumb={BREADCRUMB} title="Saisir un paiement reçu" subtitle="Le paiement est rattaché à un bail et imputé du plus ancien au plus récent. Les honoraires et le reversement sont recalculés." />
      <FormStepper steps={[{ id: "paiement", label: "Paiement", done: filled === 3 }, { id: "apres", label: "Après l’enregistrement" }]} />
      {banking ? (
        <div className="flex flex-wrap items-center gap-2 rounded-lg border border-line bg-surface px-3 py-2">
          <span className="text-caption font-semibold text-fg-muted">Remplir plus vite</span>
          <Button variant="secondary" size="sm" onClick={() => { push(bankingPaths.import); }}>
            <Icon icon={Upload} />
            Importer un relevé bancaire
          </Button>
          <Button variant="secondary" size="sm" onClick={() => { push(bankingPaths.lines); }}>
            <Icon icon={GitCompare} />
            Rapprocher automatiquement
          </Button>
        </div>
      ) : null}

      <form className="flex min-w-0 flex-col gap-3.5" noValidate onSubmit={(event) => { event.preventDefault(); void submit(); }}>
        <div className="grid min-w-0 items-start gap-3.5 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
          <StepAnchor id="paiement">
            <Card className="gap-3">
              <CardTitle as="h2">Paiement</CardTitle>
              <Select
                label="Locataire *"
                placeholder="Choisir le bail : locataire et référence"
                options={choices.options}
                value={leaseId}
                onValueChange={(value) => { setLeaseId(value); clear("leaseId"); }}
                searchable
                searchPlaceholder="Rechercher un locataire ou un bail"
                {...(errors.leaseId ? { error: errors.leaseId } : {})}
              />
              {leaseId !== "" && balance.isError ? <Alert tone="danger" title="Le solde du bail n’a pas pu être chargé">{balance.error?.message}</Alert> : null}
              {balance.data ? (
                <p className="text-caption text-fg-muted">
                  {`Solde au grand livre : ${money(balance.data.balance)} · En retard : ${money(balance.data.overdue)} · Avance déjà détenue : ${money(balance.data.advance)}`}
                </p>
              ) : null}
              <div className="grid gap-3 sm:grid-cols-2">
                <TextField
                  label={`Montant reçu, ${currencySymbol(currency)} *`}
                  placeholder={amountHint(currency)}
                  inputMode="decimal"
                  value={amount}
                  {...(errors.amount ? { error: errors.amount } : {})}
                  onChange={(event) => { setAmount(event.target.value); clear("amount"); }}
                />
                <TextField
                  label="Date de réception *"
                  type="date"
                  placeholder="AAAA-MM-JJ"
                  max={today}
                  min="2000-01-01"
                  value={receivedOn}
                  {...(errors.receivedOn ? { error: errors.receivedOn } : {})}
                  onChange={(event) => { setReceivedOn(event.target.value); clear("receivedOn"); }}
                />
                <Select label="Mode de paiement" placeholder="Choisir un mode" options={METHODS} value={method} onValueChange={(value) => { setMethod(METHODS.find((option) => option.value === value)?.value ?? method); }} />
                <TextField label="Référence bancaire" placeholder="Ex. VIR-20261116-0042" maxLength={120} value={reference} {...(errors.reference ? { error: errors.reference } : {})} onChange={(event) => { setReference(event.target.value); }} />
              </div>
              <div className="flex flex-col gap-1">
                <p id="affecter-a" className="text-caption text-fg-muted">Affecter à</p>
                {lines.length === 0 ? (
                  <p aria-labelledby="affecter-a" className="text-body text-fg-subtle">{preview === null ? "Calculé après le choix du locataire." : "Aucune échéance appelée : avance sur le bail."}</p>
                ) : (
                  <ul aria-labelledby="affecter-a" className="rounded-md border border-line">
                    {lines.map((line) => (
                      <li key={line.id} className="flex items-baseline justify-between gap-3 border-b border-line px-2.5 py-1.5 text-body last:border-b-0">
                        <span className="min-w-0 text-fg">{line.label}</span>
                        <span className="shrink-0 tabular-nums">{line.value}</span>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
              <Textarea label="Note" placeholder="Ex. Virement reçu sur le compte des mandants le 13/11" rows={3} maxLength={500} value={note} {...(errors.note ? { error: errors.note } : {})} onChange={(event) => { setNote(event.target.value); }} />
              {failure ? <Alert tone="danger" title="Paiement non enregistré">{failure}</Alert> : null}
            </Card>
          </StepAnchor>
          <StepAnchor id="apres">
            <SaisieAside chosen={leaseId !== ""} preview={preview} unavailable={unavailable} />
          </StepAnchor>
        </div>
        <FactBar filled={filled} total={3}>
          <Button variant="ghost" onClick={() => { push(agenceRoutes.encaissements); }}>Annuler</Button>
          <Button type="submit" loading={record.isPending} disabled={blocked}>Enregistrer le paiement</Button>
        </FactBar>
      </form>
    </>
  );
}
