import { CURRENCIES } from "@eguardimmo/api";
import { z } from "zod";

const id = z.uuid();
const money = z.object({ amount: z.number().int(), currency: z.enum(CURRENCIES) });
const unitRef = z.object({ id, reference: z.string(), property: z.object({ id, name: z.string() }) });

export const partiesSchema = z.object({
  data: z.array(z.object({ id, kind: z.enum(["person", "company"]), display_name: z.string(), is_anonymized: z.boolean() })),
});

export const tenanciesSchema = z.object({
  data: z.array(z.object({
    party: z.object({ id }),
    leases: z.array(z.object({ id, reference: z.string(), role: z.string(), phase: z.string(), main_unit: unitRef.nullable() })),
  })),
});

export const mandantsSchema = z.object({
  data: z.array(z.object({ party_id: id, display_name: z.string(), mandate_count: z.number().int(), running_mandate_count: z.number().int() })),
});

export const debtorsSchema = z.object({
  data: z.array(z.object({ party: z.object({ id, name: z.string().nullable() }), outstanding: money, items: z.number().int(), oldest_due_date: z.iso.date(), days_overdue: z.number().int() })),
});

export const unitsSchema = z.object({
  data: z.array(z.object({ id, reference: z.string(), property: z.object({ id, name: z.string() }), unit_type: z.object({ label: z.string() }).nullable() })),
});

export const leasesSchema = z.object({
  data: z.array(z.object({ id, reference: z.string(), main_unit: unitRef.nullable(), tenants: z.array(z.object({ id, display_name: z.string() })) })),
});
