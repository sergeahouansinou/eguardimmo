"use client";

import { useToast } from "@eguardimmo/ui";
import { z } from "zod";
import { EditDialog } from "@/components/ui/EditDialog";
import { amountExample, currencySymbol, formatAmountInput, parseAmount } from "@/lib/currency";
import type { Currency } from "@/lib/currency";
import { amountMessage, toMinor } from "../forms";
import { currencyOfMandat } from "../labels";
import { usePatchEntity } from "../queries";
import type { Mandat } from "../schemas";

const makeConditionsSchema = (currency: Currency) =>
  z.object({
    payoutDay: z.string().regex(/^(?:[1-9]|1\d|2[0-8])$/, "Indiquez un jour entre 1 et 28, par exemple 5."),
    worksLimit: z.string().trim().refine((value) => parseAmount(value, currency) !== null, amountMessage(currency)),
  });

export function ConditionsDialog({ mandat, api, onOpenChange }: { mandat: Mandat; api: boolean; onOpenChange: (open: boolean) => void }) {
  const patch = usePatchEntity();
  const toast = useToast();
  const currency = currencyOfMandat(mandat);

  return (
    <EditDialog
      open
      onOpenChange={onOpenChange}
      title="Modifier les conditions"
      description={api ? "Ce mandat est un brouillon : ses conditions se modifient directement. Une fois activé, elles passent par un avenant signé." : "Les honoraires et les dates se modifient par avenant."}
      fields={[
        { name: "payoutDay", label: "Jour de reversement", placeholder: "5", value: String(mandat.payoutDay), hint: "Entre le 1er et le 28 du mois." },
        { name: "worksLimit", label: `Travaux sans accord, jusqu'à (${currencySymbol(currency)})`, placeholder: amountExample(currency), value: formatAmountInput(mandat.worksLimitMinor, currency) },
      ]}
      schema={makeConditionsSchema(currency)}
      onSubmit={async (values) => {
        await patch.mutateAsync({
          kind: "mandat",
          id: mandat.id,
          patch: { payoutDay: Number(values.payoutDay), worksLimitMinor: toMinor(values.worksLimit ?? "0", currency) },
        });
        toast.show({ title: "Conditions mises à jour", description: `Mandat ${mandat.number}` });
      }}
    />
  );
}
