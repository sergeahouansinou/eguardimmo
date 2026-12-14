import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { Providers } from "@/app/providers";
import { ApiCampaignDetail, ApiCampaignEditor, ApiCampaignsList } from "./CampaignsScreens";

const ORG = "01934f6e-0000-7000-8000-00000000000b";
const CAMPAIGN = "01934f6e-0000-7000-8000-0000000002a1";
const BUILDING = "01934f6e-0000-7000-8000-0000000002c1";
const CAMPAIGNS = `/api/v1/org/${ORG}/campaigns`;

const state = vi.hoisted((): { push: ReturnType<typeof vi.fn> } => ({ push: vi.fn() }));

vi.mock("@/lib/env", () => ({
  dataSource: "api",
  apiEnv: () => ({ NEXT_PUBLIC_API_URL: "https://api.test", NEXT_PUBLIC_AUTH_URL: "http://localhost:3040", NEXT_PUBLIC_DATA_SOURCE: "api" }),
}));

vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: React.ReactNode }) => (
    <a href={href} {...props}>
      {children}
    </a>
  ),
}));

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: state.push, replace: vi.fn(), back: vi.fn(), prefetch: vi.fn() }),
  useSearchParams: () => new URLSearchParams(""),
  usePathname: () => "/campagnes",
}));

const metrics = { queued: 0, sending: 0, sent: 8, unknown: 0, bounced: 1, failed: 0, suppressed: 0, skipped_no_email: 1, read: 4, unsubscribed: 0 };

const campaign = {
  id: CAMPAIGN,
  subject: "Coupure d’eau lundi",
  body: "Bonjour {{ Prénom }}, coupure lundi.",
  audience: "tenants",
  audience_label: "Tous les locataires",
  building_ids: [],
  status: "sent",
  copy_to_history: true,
  scheduled_at: null,
  sending_started_at: "2026-11-19T09:00:00+00:00",
  sent_at: "2026-11-19T09:05:00+00:00",
  cancelled_at: null,
  content_purged: false,
  recipient_count: 10,
  failed_count: 1,
  metrics,
  attachments: [],
  created_by_user_id: "01934f6e-0000-7000-8000-0000000002b1",
  lock_version: 2,
  building_names: [] as string[],
  estimated_recipient_count: null as number | null,
  created_at: "2026-11-19T08:00:00+00:00",
  updated_at: "2026-11-19T09:05:00+00:00",
};

const listing = {
  data: [campaign],
  meta: { current_page: 1, from: 1, last_page: 1, path: "x", per_page: 25, to: 1, total: 1, page: 1 },
  counts: { all: 1, draft: 0, scheduled: 0, sending: 0, sent: 1, cancelled: 0 },
  stats: { this_month: 1, scheduled: 0, sent_count: 8, read_count: 4, read_rate_percent: 50, failures: 1, skipped_no_email: 1 },
};

const draft = { ...campaign, status: "draft", sending_started_at: null, sent_at: null, recipient_count: 0, failed_count: 0, lock_version: 1 };

const audiences = {
  data: [
    {
      audience: "tenants",
      label: "Tous les locataires",
      detail: "Locataires des baux signés en cours, par immeuble au choix",
      count: 12,
      without_email: 0,
      buildings: [{ id: BUILDING, name: "Résidence Les Palmiers", count: 7, without_email: 0 }],
    },
    { audience: "mandants", label: "Tous les mandants", detail: "Mandants des mandats actifs", count: 5, without_email: 0, buildings: [] },
  ],
};

interface Call {
  method: string;
  path: string;
  query: string;
  body: unknown;
}

function stubApi({ role = "owner", sendOutcomes = [200] }: { role?: string; sendOutcomes?: number[] } = {}) {
  const calls: Call[] = [];
  const outcomes = [...sendOutcomes];
  const json = (body: unknown, status = 200) => Promise.resolve(new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } }));
  vi.stubGlobal(
    "fetch",
    vi.fn<typeof fetch>((input, init) => {
      const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.toString() : input.url);
      const method = init?.method ?? "GET";
      calls.push({ method, path: url.pathname, query: url.search, body: typeof init?.body === "string" ? JSON.parse(init.body) : undefined });
      const key = `${method} ${url.pathname}`;
      if (key === "GET /api/v1/me/profiles") {
        return json({ data: [{ space: "organization", label: "Agence Soleil", meta: { organization: ORG, kind: "agency", role } }] });
      }
      if (key === "GET /api/v1/me") return json({ data: { id: "01934f6e-0000-7000-8000-0000000000b1", name: "Jeanne Dupont", email: "jeanne@example.com", email_verified_at: null, last_login_at: null, previous_login_at: null } });
      if (key === `GET ${CAMPAIGNS}`) return json(listing);
      if (key === `GET ${CAMPAIGNS}/audiences`) return json(audiences);
      if (key === `GET ${CAMPAIGNS}/${CAMPAIGN}`) return json({ data: campaign });
      if (key === `POST ${CAMPAIGNS}`) return json({ data: draft }, 201);
      if (key === `PATCH ${CAMPAIGNS}/${CAMPAIGN}`) return json({ data: { ...draft, lock_version: 2 } });
      if (key === `POST ${CAMPAIGNS}/${CAMPAIGN}/send`) {
        const status = outcomes.shift() ?? 200;
        return status === 200 ? json({ data: { ...campaign, status: "sending" } }) : json({ type: "about:blank", title: "Preuve requise", status, code: "reauthentication_required" }, status);
      }
      if (key === `POST ${CAMPAIGNS}/${CAMPAIGN}/schedule`) return json({ data: { ...draft, status: "scheduled", scheduled_at: "2027-01-05T08:00:00+00:00" } });
      if (key === `POST ${CAMPAIGNS}/test`) return json({ data: { sent_to: "jeanne@example.com", subject: "Test", sent_at: "2026-11-19T09:00:00+00:00" } });
      if (key === "POST /auth/reauthenticate/two-factor") return json({ data: { reauthenticated: true } });
      return json({ type: "about:blank", title: "Route non prévue", status: 500, code: "server_error" }, 500);
    }),
  );
  return calls;
}

function renderWith(children: React.ReactNode) {
  return render(
    <Providers>
      <TooltipProvider>
        <ToastProvider>{children}</ToastProvider>
      </TooltipProvider>
    </Providers>,
  );
}

beforeEach(() => {
  state.push.mockReset();
});

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("campagnes de l'agence, branchées sur l'API", () => {
  it("liste les campagnes de l'organisation lues sur le serveur, sans donnée de démonstration", async () => {
    const calls = stubApi();
    renderWith(<ApiCampaignsList />);

    const table = await screen.findByRole("table", { name: "Campagnes" });
    expect(within(table).getAllByRole("row")).toHaveLength(2);
    expect(within(table).getByRole("link", { name: "Coupure d’eau lundi" }).getAttribute("href")).toBe(`/campagnes/${CAMPAIGN}`);
    expect(within(table).getByText("Tous les locataires")).toBeTruthy();
    expect(within(table).getByText("10 locataires")).toBeTruthy();
    expect(within(table).getByText("19/11/2026, 10:05")).toBeTruthy();
    expect(within(table).getByText("4 sur 8")).toBeTruthy();
    expect(within(table).getByText("Envoyée, 1 échec")).toBeTruthy();
    expect(screen.getByText("4 lus sur 8 envois")).toBeTruthy();
    expect(screen.getByText("1 destinataire sans e-mail valide")).toBeTruthy();
    expect(screen.getByText("Affichage de 1 à 1 sur 1")).toBeTruthy();
    expect(calls.find((call) => call.method === "GET" && call.path === CAMPAIGNS)?.query).toBe("?page=1&per_page=25");
    expect(screen.queryByText(/Assemblée générale/)).toBeNull();
  });

  it("filtre par onglet, cherche dans tout et trie côté serveur", async () => {
    const user = userEvent.setup();
    const calls = stubApi();
    renderWith(<ApiCampaignsList />);
    const table = await screen.findByRole("table", { name: "Campagnes" });
    const lastQuery = () => calls.filter((call) => call.path === CAMPAIGNS).at(-1)?.query;

    await user.click(screen.getByRole("tab", { name: /Envoyées/ }));
    await waitFor(() => { expect(lastQuery()).toBe("?status=sent&page=1&per_page=25"); });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher une campagne" }), "eau");
    await waitFor(() => { expect(lastQuery()).toBe("?status=sent&search=eau&search_in=all&page=1&per_page=25"); });
    await user.click(within(table).getByRole("button", { name: /Campagne/ }));
    await waitFor(() => { expect(lastQuery()).toContain("sort=subject&direction=asc"); });
  });

  it("refuse l'écran à un comptable sans interroger les campagnes", async () => {
    const calls = stubApi({ role: "accountant" });
    renderWith(<ApiCampaignsList />);

    expect(await screen.findByText("Accès réservé")).toBeTruthy();
    expect(calls.filter((call) => call.path.startsWith(CAMPAIGNS))).toEqual([]);
  });

  it("affiche le suivi d'une campagne envoyée depuis le serveur", async () => {
    stubApi();
    renderWith(<ApiCampaignDetail id={CAMPAIGN} />);

    const region = await screen.findByRole("region", { name: "Suivi de l’envoi" });
    expect(within(region).getByText("10 sur 10 traités")).toBeTruthy();
  });

  it("envoie une campagne : brouillon créé, code 2FA demandé, puis envoi rejoué avec la même campagne", async () => {
    const user = userEvent.setup();
    const calls = stubApi({ sendOutcomes: [403, 200] });
    renderWith(<ApiCampaignEditor />);

    await user.type(await screen.findByRole("textbox", { name: /Objet/ }), "Coupure d’eau lundi");
    await user.click(screen.getByRole("textbox", { name: /Contenu/ }));
    await user.paste("Bonjour {{ Prénom }}, coupure lundi.");
    await user.click(screen.getByRole("button", { name: "Envoyer à 12 locataires" }));
    await user.click(await screen.findByRole("button", { name: "Envoyer maintenant" }));

    const proof = await screen.findByRole("dialog", { name: "Confirmez votre identité" });
    expect(state.push).not.toHaveBeenCalled();
    await user.type(within(proof).getByRole("textbox", { name: /Code de double authentification/ }), "123456");
    await user.click(within(proof).getByRole("button", { name: "Confirmer" }));

    await waitFor(() => { expect(state.push).toHaveBeenCalledWith(`/campagnes/${CAMPAIGN}`); });
    const sequence = calls.filter((call) => call.method !== "GET").map((call) => `${call.method} ${call.path.replace(CAMPAIGNS, "").replace(CAMPAIGN, ":id")}`);
    expect(sequence).toEqual(["POST ", "POST /:id/send", "POST /auth/reauthenticate/two-factor", "PATCH /:id", "POST /:id/send"]);
  });

  it("programme l'envoi après confirmation, à l'heure de Paris", async () => {
    const user = userEvent.setup();
    const calls = stubApi();
    renderWith(<ApiCampaignEditor />);

    await user.click(await screen.findByRole("radio", { name: /Tous les mandants/ }));
    expect(screen.getByText("5 mandants sur 5 ont une adresse e-mail")).toBeTruthy();
    await user.type(screen.getByRole("textbox", { name: /Objet/ }), "Reversements");
    await user.type(screen.getByRole("textbox", { name: /Contenu/ }), "Calendrier joint.");
    expect(screen.getByText("2 champs obligatoires sur 2 remplis")).toBeTruthy();
    await user.click(screen.getByRole("radio", { name: "Programmer" }));
    await user.click(screen.getByRole("button", { name: "Programmer pour 5 mandants" }));
    expect(screen.getByText("Choisissez la date et l’heure d’envoi")).toBeTruthy();
    fireEvent.change(screen.getByLabelText("Date et heure"), { target: { value: "2027-01-05T09:00" } });
    await user.click(screen.getByRole("button", { name: "Programmer pour 5 mandants" }));
    expect(calls.filter((call) => call.method !== "GET")).toEqual([]);
    await user.click(await screen.findByRole("button", { name: "Programmer" }));

    await waitFor(() => { expect(state.push).toHaveBeenCalledWith(`/campagnes/${CAMPAIGN}`); });
    const writes = calls.filter((call) => call.method !== "GET");
    expect(writes[0]?.body).toMatchObject({ audience: "mandants", building_ids: [], subject: "Reversements" });
    expect(writes[1]?.body).toEqual({ scheduled_at: "2027-01-05T09:00:00+01:00" });
  });

  it("envoie un test à l'auteur seulement, sans créer de campagne", async () => {
    const user = userEvent.setup();
    const calls = stubApi();
    renderWith(<ApiCampaignEditor />);

    await user.type(await screen.findByRole("textbox", { name: /Objet/ }), "Test");
    await user.type(screen.getByRole("textbox", { name: /Contenu/ }), "Bonjour.");
    await user.click(screen.getByRole("button", { name: "Recevoir un test" }));

    expect(await screen.findByText("Test envoyé à jeanne@example.com")).toBeTruthy();
    expect(calls.filter((call) => call.method !== "GET").map((call) => call.path)).toEqual([`${CAMPAIGNS}/test`]);
  });
});
