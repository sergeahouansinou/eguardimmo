import { currencyOfCountry } from "@eguardimmo/api";
import { z } from "zod";
import { isoDayOrNull } from "@/lib/dates";
import { MandatesApiError, invalid } from "../api/apiErrors";
import { apiTermListSchema } from "../api/apiSchemas";
import type { Transport } from "../api/apiTransport";
import { isValidIban } from "../forms";

export const DUPLICATE_PARTY_CODE = "party_possible_duplicate";
export const DUPLICATE_PARTY_MESSAGE = "Un contact de votre agence ressemble à celui-ci. Vérifiez le carnet d'adresses, ou créez la fiche quand même.";

export const MANDANT_KINDS = ["particulier", "societe", "indivision"] as const;

export const mandantCreationSchema = z
  .object({
    type: z.enum(MANDANT_KINDS),
    firstName: z.string().trim().max(120, "Le prénom ne dépasse pas 120 caractères."),
    lastName: z.string().trim().max(120, "Le nom ne dépasse pas 120 caractères."),
    companyName: z.string().trim().max(200, "La dénomination ne dépasse pas 200 caractères."),
    profession: z.string().trim().max(120, "La profession ne dépasse pas 120 caractères.").refine((value) => !/[<>]/.test(value), "Les caractères < et > ne sont pas acceptés."),
    birthDate: z.string().refine((value) => value === "" || isoDayOrNull(value) !== null, "Saisissez une date valide, par exemple 14/05/1971."),
    email: z.email("Saisissez une adresse e-mail valide, par exemple claire.vasseur@example.com."),
    mobile: z.string().trim().max(30, "Le numéro est trop long."),
    address: z.string().trim().max(200, "L'adresse ne dépasse pas 200 caractères."),
    postalCode: z.string().trim().max(20, "Le code postal est trop long."),
    city: z.string().trim().max(100, "La ville ne dépasse pas 100 caractères."),
    country: z.string().length(2),
    accountHolder: z.string().trim().min(1, "Indiquez le titulaire du compte.").max(200, "Le titulaire ne dépasse pas 200 caractères."),
    iban: z.string().trim().refine(isValidIban, "Cet IBAN n'est pas valide. Vérifiez la saisie, par exemple FR76 3000 6000 0112 3456 7890 189."),
    invite: z.boolean(),
  })
  .superRefine((values, context) => {
    if (values.type === "particulier") {
      if (values.firstName === "") context.addIssue({ code: "custom", path: ["firstName"], message: "Indiquez le prénom." });
      if (values.lastName === "") context.addIssue({ code: "custom", path: ["lastName"], message: "Indiquez le nom." });
    } else if (values.companyName === "") {
      context.addIssue({ code: "custom", path: ["companyName"], message: "Indiquez la dénomination." });
    }
    if ((values.address === "") !== (values.city === "")) {
      context.addIssue({ code: "custom", path: [values.address === "" ? "address" : "city"], message: "Indiquez à la fois l'adresse et la ville, ou laissez les deux vides." });
    }
  });

export type MandantCreationValues = z.infer<typeof mandantCreationSchema>;

export const MANDANT_CREATION_DEFAULTS: MandantCreationValues = {
  type: "particulier",
  firstName: "",
  lastName: "",
  companyName: "",
  profession: "",
  birthDate: "",
  email: "",
  mobile: "",
  address: "",
  postalCode: "",
  city: "",
  country: "FR",
  accountHolder: "",
  iban: "",
  invite: true,
};

const LETTERS = Array.from({ length: 26 }, (_, index) => String.fromCharCode(65 + index));
const countryNames = new Intl.DisplayNames(["fr"], { type: "region" });

export const COUNTRY_OPTIONS = LETTERS.flatMap((first) => LETTERS.map((second) => `${first}${second}`))
  .filter((code) => currencyOfCountry(code) !== undefined)
  .map((code) => ({ value: code, label: countryNames.of(code) ?? code }))
  .sort((left, right) => left.label.localeCompare(right.label, "fr"));

const LEGAL_FORM_KEYS = { societe: ["sci", "sc"], indivision: ["joint_ownership"] } as const;

export function partyPayload(values: MandantCreationValues, legalFormTermId: string | null, allowDuplicate: boolean): Record<string, unknown> {
  const person = values.type === "particulier";
  const phone = values.mobile === "" ? [] : [{ type: "phone", value: values.mobile, primary: true }];
  return {
    kind: person ? "person" : "company",
    ...(person
      ? {
          first_name: values.firstName,
          last_name: values.lastName,
          ...(values.profession === "" ? {} : { profession: values.profession }),
          ...(values.birthDate === "" ? {} : { birth_date: values.birthDate }),
        }
      : { company_name: values.companyName, legal_form_term_id: legalFormTermId }),
    ...(values.address === "" ? {} : { address: { line1: values.address, postal_code: values.postalCode, city: values.city, country: values.country } }),
    contact_points: [{ type: "email", value: values.email, primary: true }, ...phone],
    ...(allowDuplicate ? { allow_duplicate: true } : {}),
  };
}

const createdPartySchema = z.object({ data: z.object({ id: z.guid(), display_name: z.string() }) });

async function legalFormId(transport: Transport, type: keyof typeof LEGAL_FORM_KEYS): Promise<string> {
  const terms = (await transport.get("/catalog/vocabularies/legal_form/terms", apiTermListSchema)).data.filter((term) => !term.archived);
  const match = LEGAL_FORM_KEYS[type].map((key) => terms.find((term) => term.key === key)).find((term) => term !== undefined);
  if (!match) throw invalid("Cette forme juridique n'est pas disponible dans vos listes. Ajoutez-la depuis les réglages, ou choisissez un autre type.", "type");
  return match.id;
}

export async function createParty(transport: Transport, values: MandantCreationValues, allowDuplicate: boolean): Promise<{ id: string; name: string }> {
  const termId = values.type === "particulier" ? null : await legalFormId(transport, values.type);
  const { data } = await transport.post("/parties", createdPartySchema, partyPayload(values, termId, allowDuplicate));
  return { id: data.id, name: data.display_name };
}

export interface FollowUpFailure {
  what: "iban" | "piece";
  message: string;
  securityLink: boolean;
}

const SECURITY_MESSAGES: Readonly<Record<string, string>> = {
  two_factor_required: "Activez la double authentification sur votre compte, puis réessayez.",
  reauthentication_required: "Confirmez votre identité avec un code de double authentification, puis réessayez.",
};

function failureOf(what: FollowUpFailure["what"], error: unknown): FollowUpFailure {
  const code = error instanceof MandatesApiError ? error.code : "";
  const security = SECURITY_MESSAGES[code];
  if (security) return { what, message: security, securityLink: true };
  return { what, message: error instanceof Error ? error.message : "L'enregistrement a échoué.", securityLink: false };
}

export async function saveFollowUps(
  transport: Transport,
  partyId: string,
  values: MandantCreationValues,
  identityFile: File | null,
  only: readonly FollowUpFailure["what"][] = ["iban", "piece"],
): Promise<FollowUpFailure[]> {
  const failures: FollowUpFailure[] = [];
  if (only.includes("iban")) {
    try {
      await transport.post(`/parties/${encodeURIComponent(partyId)}/bank-accounts`, z.unknown(), { iban: values.iban.replace(/\s+/g, "").toUpperCase(), holder_name: values.accountHolder });
    } catch (error: unknown) {
      failures.push(failureOf("iban", error));
    }
  }
  if (only.includes("piece") && identityFile !== null) {
    const form = new FormData();
    form.append("file", identityFile);
    form.append("category", "supporting");
    form.append("subject_type", "party");
    form.append("subject_id", partyId);
    try {
      await transport.post("/documents/files", z.unknown(), form);
    } catch (error: unknown) {
      failures.push(failureOf("piece", error));
    }
  }
  return failures;
}
