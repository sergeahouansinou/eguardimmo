"use client";

import type { Currency } from "@eguardimmo/api";
import { FilterButton, TextField } from "@eguardimmo/ui";
import { useState } from "react";
import { currencySymbol, formatAmountInput, formatCurrency, parseAmount } from "@/lib/currency";

export interface AmountRange {
  amountMin: number | null;
  amountMax: number | null;
}

export function amountRangeText({ amountMin, amountMax }: AmountRange, currency: Currency): string {
  if (amountMin !== null && amountMax !== null) return `${formatCurrency(amountMin, currency)} à ${formatCurrency(amountMax, currency)}`;
  if (amountMin !== null) return `dès ${formatCurrency(amountMin, currency)}`;
  return amountMax === null ? "" : `jusqu’à ${formatCurrency(amountMax, currency)}`;
}

function AmountField({ label, currency, value, onChange }: { label: string; currency: Currency; value: number | null; onChange: (value: number | null) => void }) {
  const format = (minor: number | null) => (minor === null ? "" : formatAmountInput(minor, currency));
  const [text, setText] = useState(() => format(value));
  const [synced, setSynced] = useState(value);
  const parsed = text.trim() === "" ? null : parseAmount(text, currency);
  const invalid = text.trim() !== "" && parsed === null;

  if (value !== synced) {
    setSynced(value);
    if (parsed !== value) setText(format(value));
  }

  return (
    <TextField
      label={`${label} (${currencySymbol(currency)})`}
      placeholder="Ex. 500"
      inputMode="decimal"
      value={text}
      {...(invalid ? { error: "Montant illisible." } : {})}
      onChange={(event) => {
        const next = event.target.value;
        setText(next);
        const minor = next.trim() === "" ? null : parseAmount(next, currency);
        if (next.trim() === "" || minor !== null) onChange(minor);
      }}
    />
  );
}

export function AmountFilter({ range, currency, onChange }: { range: AmountRange; currency: Currency; onChange: (range: AmountRange) => void }) {
  const text = amountRangeText(range, currency);
  return (
    <FilterButton label="Montant" {...(text === "" ? {} : { value: text, onClear: () => { onChange({ amountMin: null, amountMax: null }); } })}>
      <AmountField label="Montant minimum" currency={currency} value={range.amountMin} onChange={(amountMin) => { onChange({ ...range, amountMin }); }} />
      <AmountField label="Montant maximum" currency={currency} value={range.amountMax} onChange={(amountMax) => { onChange({ ...range, amountMax }); }} />
    </FilterButton>
  );
}
