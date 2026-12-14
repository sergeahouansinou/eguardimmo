import { z } from 'zod';
import { isoCurrency } from '../../../orgapi/currency';
import { VAT_REGIMES } from '../model';

const money = z.object({ amount: z.number().int(), currency: z.string().length(3) });

export const apiLegalIdentitySchema = z.object({
  legal_name: z.string(),
  address: z.object({
    line1: z.string(),
    line2: z.string().nullish(),
    postal_code: z.string(),
    city: z.string(),
    country: z.string(),
  }),
  phone: z.string().nullable(),
  contact_email: z.string().nullable(),
  siren: z.string(),
  siret: z.string().nullable(),
  vat_number: z.string().nullable(),
  legal_form: z.string().nullable(),
  share_capital: money.nullable(),
  registry_city: z.string().nullable(),
  professional_card_number: z.string().nullable(),
  professional_card_issuer: z.string().nullable(),
  guarantee_provider: z.string().nullable(),
  guarantee_amount: money.nullable(),
  vat_regime: z.enum(VAT_REGIMES),
  vat_on_debits: z.boolean(),
  payment_terms_days: z.number().int().nullable(),
});

export const apiLegalIdentityResponse = z.object({ data: apiLegalIdentitySchema });
export const apiOrganizationResponse = z.object({
  data: z.object({ country: z.string().regex(/^[A-Z]{2}$/), currency: isoCurrency, logo_url: z.string().regex(/^\/api\/v1\/org\/[0-9a-f-]{36}\/logo\?v=[0-9a-f-]{36}$/).nullable() }),
});

export const apiProfessionalCardsResponse = z.object({
  data: z.array(z.object({ type: z.object({ semantic_key: z.string().nullable() }), expires_on: z.iso.date().nullable() })),
  meta: z.object({ next_cursor: z.string().nullable() }),
});

export type ApiLegalIdentity = z.infer<typeof apiLegalIdentitySchema>;
