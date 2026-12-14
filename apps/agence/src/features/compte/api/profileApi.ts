import type { ApiClient } from "@eguardimmo/api";
import { z } from "zod";

export const CIVILITIES = ["mrs", "mr"] as const;
export const CIVILITY_OPTIONS = [
  { value: "none", label: "Non précisée" },
  { value: "mrs", label: "Madame" },
  { value: "mr", label: "Monsieur" },
];

export const ROLE_LABELS = { owner: "Titulaire", admin: "Administrateur", manager: "Gestionnaire", accountant: "Comptable" } as const;

const memberSchema = z.object({
  id: z.string().min(1),
  first_name: z.string(),
  last_name: z.string(),
  role: z.enum(["owner", "admin", "manager", "accountant"]),
  status: z.enum(["active", "invited", "disabled"]),
  two_factor: z.enum(["enabled", "disabled", "pending"]),
  joined_at: z.string().nullable(),
  self: z.boolean(),
  civility: z.enum(CIVILITIES).nullish(),
  job_title: z.string().nullish(),
});
export type OrgMember = z.infer<typeof memberSchema>;

const membersSchema = z.object({ data: z.array(memberSchema), meta: z.object({ two_factor_required: z.boolean() }) });
const organizationSchema = z.object({ data: z.object({ timezone: z.string() }) });
const signInSchema = z.object({
  data: z.object({ failed_attempts: z.number().int().min(0), last_new_device_at: z.string().nullable(), password_changed_at: z.string().nullable() }),
});

export const profileFormSchema = z.object({
  civility: z.enum(["none", ...CIVILITIES]),
  firstName: z.string().trim().min(1, "Saisissez votre prénom.").max(60, "60 caractères au maximum."),
  lastName: z.string().trim().min(1, "Saisissez votre nom.").max(60, "60 caractères au maximum."),
  jobTitle: z.string().trim().max(120, "120 caractères au maximum."),
});
export type ProfileFormValues = z.infer<typeof profileFormSchema>;

export const toFormValues = (member: OrgMember): ProfileFormValues => ({
  civility: member.civility ?? "none",
  firstName: member.first_name,
  lastName: member.last_name,
  jobTitle: member.job_title ?? "",
});

const base = (organizationId: string) => `/api/v1/org/${encodeURIComponent(organizationId)}`;

export async function fetchTeam(client: ApiClient, organizationId: string) {
  return membersSchema.parse(await client.get(`${base(organizationId)}/members`));
}

export async function fetchTimezone(client: ApiClient, organizationId: string): Promise<string> {
  return organizationSchema.parse(await client.get(base(organizationId))).data.timezone;
}

export async function saveProfile(client: ApiClient, organizationId: string, values: ProfileFormValues): Promise<void> {
  await client.patch(`${base(organizationId)}/profile`, {
    first_name: values.firstName,
    last_name: values.lastName,
    civility: values.civility === "none" ? null : values.civility,
    job_title: values.jobTitle === "" ? null : values.jobTitle,
  });
}

export async function saveTwoFactorRequirement(client: ApiClient, organizationId: string, required: boolean): Promise<void> {
  await client.put(`${base(organizationId)}/security`, { two_factor_required: required });
}

export async function fetchSignInActivity(client: ApiClient) {
  return signInSchema.parse(await client.get("/api/v1/me/sign-in-activity")).data;
}
