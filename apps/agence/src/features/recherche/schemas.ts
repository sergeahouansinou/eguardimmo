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

export const portfolioSchema = z.object({
  data: z.array(z.object({
    unit: z.object({
      id,
      reference: z.string(),
      address: z.object({ line1: z.string(), postal_code: z.string(), city: z.string() }),
      unit_type: z.object({ label: z.string().nullable() }).nullable(),
      cover_photo_id: id.nullable(),
    }),
    mandate: z.object({ mandant: z.object({ display_name: z.string().nullable() }) }).nullable(),
  })),
});

export const mandantRowsSchema = z.object({
  data: z.array(z.object({ mandant: z.object({ id }), mandate: z.object({ reference: z.string() }), unit_count: z.number().int() })),
});

export const accountsSchema = z.object({
  data: z.array(z.object({ id, code: z.string(), role: z.string(), balances: z.array(money) })),
});

export const subAccountsSchema = z.object({
  data: z.array(z.object({ party: z.object({ id, name: z.string().nullable() }), balance: money, lines: z.number().int() })),
});

export const documentsSchema = z.object({
  data: z.array(z.object({ id, created_at: z.string(), file: z.object({ name: z.string() }), subject: z.object({ label: z.string().nullable() }).nullable() })),
});

export const totalSchema = z.object({ meta: z.object({ total: z.number().int() }) });
export const mandantTotalSchema = z.object({ kpis: z.object({ mandants: z.object({ total: z.number().int() }) }) });

export const leasesSchema = z.object({
  data: z.array(z.object({ id, reference: z.string(), main_unit: unitRef.nullable(), tenants: z.array(z.object({ id, display_name: z.string() })) })),
});
