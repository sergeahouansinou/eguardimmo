"use client";

import { Alert, Button, Chip, Icon, Select, TextField } from "@eguardimmo/ui";
import { Download } from "lucide-react";
import { useSearchParams } from "next/navigation";
import { useState } from "react";
import type { SubmitEvent } from "react";
import { PageFrame } from "@/features/kit";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { downloadCsv, toCsv } from "@/lib/csv";
import { useLeaseOptions, useStatement } from "./hooks";
import { comptabilitePaths } from "./paths";
import type { StatementInput } from "./schemas";
import { StatementResult } from "./StatementResult";
import { currencyChoices, defaultPeriod, periodPresets, validateStatement } from "./statementForm";
import type { StatementFormErrors } from "./statementForm";
import { statementCsvRows } from "./statementView";

export function StatementPage() {
  const requestedLease = useSearchParams().get("bail") ?? "";
  const leases = useLeaseOptions();
  const [today] = useState(todayIso);
  const period = defaultPeriod(today);
  const presets = periodPresets(today);
  const [lease, setLease] = useState(requestedLease);
  const [currency, setCurrency] = useState("");
  const [from, setFrom] = useState(period.from);
  const [to, setTo] = useState(period.to);
  const [errors, setErrors] = useState<StatementFormErrors>({});
  const [submitted, setSubmitted] = useState<StatementInput | null>(null);

  const chosen = leases.data?.find((option) => option.id === lease);
  const effectiveCurrency = currency === "" ? (chosen?.currency ?? "EUR") : currency;
  const automatic = submitted === null && requestedLease !== "" && chosen !== undefined ? { lease: chosen.id, currency: chosen.currency, from: period.from, to: period.to } : null;
  const statement = useStatement(submitted ?? automatic);

  const exportCsv = () => {
    if (statement.data === undefined) return;
    const reference = leases.data?.find((option) => option.id === statement.data?.leaseId)?.reference ?? statement.data.leaseId;
    downloadCsv(`releve-${reference}-${statement.data.from}-${statement.data.to}.csv`, toCsv(["Date", "Journal", "Pièce", "Libellé", "Débit", "Crédit", "Solde"], statementCsvRows(statement.data)));
  };

  const submit = (event: SubmitEvent<HTMLFormElement>) => {
    event.preventDefault();
    const result = validateStatement({ lease, currency: effectiveCurrency, from, to });
    if ("errors" in result) {
      setErrors(result.errors);
      return;
    }
    setErrors({});
    setSubmitted(result.input);
  };

  return (
    <PageFrame
      crumbs={[{ label: "Finances" }, { label: "Comptabilité", href: comptabilitePaths.accounts }, { label: "Relevé de compte" }]}
      title="Relevé de compte"
      description="Le compte d’un bail ligne à ligne : appels, paiements, régularisations et solde progressif."
      actions={
        <Button variant="secondary" onClick={exportCsv} disabled={statement.data === undefined}>
          <Icon icon={Download} />
          Excel (CSV)
        </Button>
      }
    >
      {leases.isError ? <QueryFailure error={leases.error} label="La liste des baux" onRetry={leases.refetch} /> : null}
      <form onSubmit={submit} noValidate aria-label="Critères du relevé" className="grid gap-2 sm:grid-cols-2 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)_minmax(0,1fr)_minmax(0,1fr)_auto] lg:items-end">
        <Select
          label="Bail"
          placeholder={leases.data === undefined ? "Chargement des baux" : "Choisir un bail"}
          options={(leases.data ?? []).map((option) => ({ value: option.id, label: option.label }))}
          value={lease}
          onValueChange={(value) => {
            setLease(value);
            setCurrency("");
          }}
          searchable
          searchPlaceholder="Rechercher un bail"
          disabled={leases.data === undefined}
          error={errors.lease}
        />
        <Select label="Devise" placeholder="Devise" options={currencyChoices(chosen).map((code) => ({ value: code, label: code }))} value={effectiveCurrency} onValueChange={setCurrency} error={errors.currency} />
        <TextField label="Du" placeholder="AAAA-MM-JJ" type="date" value={from} error={errors.from} onChange={(event) => { setFrom(event.target.value); }} />
        <TextField label="Au" placeholder="AAAA-MM-JJ" type="date" value={to} error={errors.to} onChange={(event) => { setTo(event.target.value); }} />
        <Button type="submit" variant="primary" loading={statement.isFetching && statement.data === undefined}>
          Afficher le relevé
        </Button>
      </form>
      <div role="group" aria-label="Périodes prédéfinies" className="flex flex-wrap gap-2">
        {presets.map((preset) => (
          <Chip
            key={preset.id}
            pressed={from === preset.from && to === preset.to}
            onClick={() => {
              setFrom(preset.from);
              setTo(preset.to);
            }}
          >
            {preset.label}
          </Chip>
        ))}
      </div>
      {submitted === null && automatic === null ? (
        <Alert tone="info">Choisissez un bail et une période pour afficher le relevé.</Alert>
      ) : statement.isError ? (
        <QueryFailure error={statement.error} label="Le relevé" onRetry={statement.refetch} />
      ) : statement.data === undefined ? (
        <LoadingPanel label="Le relevé" />
      ) : (
        <StatementResult statement={statement.data} />
      )}
    </PageFrame>
  );
}
