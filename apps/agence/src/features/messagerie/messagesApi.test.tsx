import { StaffWriteButton } from "@eguardimmo/messagerie";
import { useGestionNavigation } from "@eguardimmo/gestion";
import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { Providers } from "@/app/providers";
import { bindLot } from "@/features/gestion/bind";
import { mandantListJson, mandateListJson } from "@/features/portefeuille/api/reportingTesting";
import locationResponses from "@/features/location/testing/responses.json";
import { ApiMessagesHome, ApiNewMessage, ApiTeamInbox, ApiThreadScreen } from "./MessagesScreens";

const ORG = "01934f6e-0000-7000-8000-00000000000b";
const THREAD = "01934f6e-0000-7000-8000-0000000001a1";
const TENANT = "01934f6e-0000-7000-8000-0000000001b1";
const LEASE = "01934f6e-0000-7000-8000-0000000001c1";
const CONVERSATIONS = `/api/v1/org/${ORG}/conversations`;
const EXTERNAL = `${CONVERSATIONS}/external`;
const REPORTING = `/api/v1/org/${ORG}/reporting`;
const INTERVENTIONS = `/api/v1/org/${ORG}/interventions`;
const INTERVENTION = "01934f6e-0000-7000-8000-0000000001e9";
const FILE = "01934f6e-0000-7000-8000-0000000001e1";

const leaseRow = locationResponses.leases.data[0];
if (leaseRow === undefined) throw new Error("fixture de bail absente");
const leaseDetail = { ...locationResponses.detail.data, id: LEASE };

const state = vi.hoisted((): { search: string; push: ReturnType<typeof vi.fn> } => ({ search: "", push: vi.fn() }));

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
  useSearchParams: () => new URLSearchParams(state.search),
  usePathname: () => "/messages",
}));

const thread = {
  id: THREAD,
  kind: "tenant",
  subject: "Quittance de novembre",
  status: "open",
  closed_at: null,
  party: { id: TENANT, name: "Awa Koffi" },
  lease: { id: LEASE, reference: "BAIL-2026-001" },
  mandate: null,
  assignee: null,
  preview: "Bonjour, pouvez-vous m’envoyer ma quittance ?",
  last_message_at: "2026-11-19T09:00:00+00:00",
  last_author_side: "tenant",
  last_author_name: "Awa Koffi",
  unread: false,
  archived: false,
  awaiting_reply: true,
  message_count: 1,
  has_attachments: false,
  counterpart_last_read_at: null,
  muted_until: null,
  muted_reason: null,
};

const message = {
  id: "01934f6e-0000-7000-8000-0000000001f1",
  client_id: null,
  author: { id: TENANT, name: "Awa Koffi", side: "tenant" },
  mine: false,
  body: "Bonjour, pouvez-vous m’envoyer ma quittance ?",
  sent_at: "2026-11-19T09:00:00+00:00",
  redacted: false,
  redaction_reason: null,
  attachments: [],
};

const unified = {
  data: [{ ...thread, unread: true, party_type: "individual" }],
  meta: {
    page: 1,
    per_page: 25,
    total: 1,
    last_page: 1,
    tabs: { all: 1, unread: 1, owner: 0, tenant: 1 },
    kpis: {
      unread: { total: 4, tenant: 2, owner: 2 },
      stale: { count: 1, oldest: { conversation_id: THREAD, party_name: "Louis Petit", lease: { id: LEASE, reference: "BAIL-2026-004" } } },
      response_time: { average_minutes: 185, replies_count: 7, window_days: 30 },
    },
  },
};

interface Write {
  method: string;
  path: string;
  body: unknown;
}

function stubApi({ role = "owner", interventionsByLease = [] as unknown[] }: { role?: string; interventionsByLease?: unknown[] } = {}) {
  const urls: string[] = [];
  const writes: Write[] = [];
  const routes: Record<string, unknown> = {
    "/api/v1/me/profiles": { data: [{ space: "organization", label: "Agence Soleil", meta: { organization: ORG, kind: "agency", role } }] },
    "/api/v1/me": { data: { id: "01934f6e-0000-7000-8000-0000000000b1", name: "Jeanne Dupont", email: "jeanne@example.com", email_verified_at: null, last_login_at: null, previous_login_at: null } },
    [EXTERNAL]: unified,
    [`${REPORTING}/mandants`]: mandantListJson(),
    [`${REPORTING}/mandates`]: mandateListJson(),
    [`${REPORTING}/leases`]: { ...locationResponses.leases, data: [{ ...leaseRow, id: LEASE, reference: "BAIL-2026-001", tenants: [{ id: TENANT, display_name: "Awa Koffi" }] }], meta: { ...locationResponses.leases.meta, last_page: 1 } },
    [`${REPORTING}/leases/${LEASE}`]: { data: leaseDetail },
    [`${CONVERSATIONS}/unread`]: { data: { internal: 0, tenant: 1, owner: 2 } },
    [`${CONVERSATIONS}/recipients`]: { data: [] },
    [CONVERSATIONS]: { data: [thread], meta: { has_more: false, next_cursor: null, counts: { all: 1, awaiting: 1, unread: 0, sent: 0, archived: 0 } } },
    [`${CONVERSATIONS}/${THREAD}`]: { data: { ...thread, messages: [message], messages_meta: { has_more: false, next_cursor: null }, attachments: [{ id: FILE, name: "evier-fuite.jpg", mime_type: "image/jpeg", size_bytes: 1_468_006, sent_at: "2026-11-12T10:00:00+00:00" }] } },
    [`${CONVERSATIONS}/${THREAD}/messages`]: { data: [], meta: { has_more: false, next_cursor: null, status: "open", counterpart_last_read_at: null } },
  };
  vi.stubGlobal(
    "fetch",
    vi.fn<typeof fetch>((input, init) => {
      const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.toString() : input.url);
      urls.push(`${url.pathname}${url.search}`);
      const method = init?.method ?? "GET";
      if (method !== "GET") {
        writes.push({ method, path: url.pathname, body: typeof init?.body === "string" ? JSON.parse(init.body) : init?.body });
        const created = { data: { ...thread, messages: [message], messages_meta: { has_more: false, next_cursor: null } } };
        return Promise.resolve(new Response(JSON.stringify(created), { status: 200, headers: { "Content-Type": "application/json" } }));
      }
      const interventions = url.searchParams.has("lease_id") ? interventionsByLease : [{ id: INTERVENTION, title: "Fuite", priority: "urgent" }];
      const known = url.pathname === INTERVENTIONS ? { data: interventions } : routes[url.pathname];
      const body = known ?? { type: "about:blank", title: "Route non prévue", status: 500, code: "server_error" };
      return Promise.resolve(new Response(JSON.stringify(body), { status: known === undefined ? 500 : 200, headers: { "Content-Type": "application/json" } }));
    }),
  );
  return Object.assign(urls, { writes });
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

const staffCalls = (urls: string[]) => urls.filter((url) => /[?&]kind=(tenant|owner)\b/.test(url));

beforeEach(() => {
  state.search = "";
  state.push.mockReset();
});

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("boîte des conversations externes de l'agence, branchée sur l'API", () => {
  it("affiche les indicateurs, les onglets et les lignes servis par la boîte unifiée", async () => {
    const urls = stubApi();

    renderWith(<ApiMessagesHome />);

    const row = await screen.findByRole("link", { name: /Quittance de novembre/ });
    expect(row.getAttribute("href")).toBe(`/messages/fil/${THREAD}`);
    expect(row.textContent).toContain("BAIL-2026-001 · Quittance de novembre");
    expect(row.textContent).toContain("Locataire");
    expect(urls).toContain(`${EXTERNAL}?page=1&per_page=25`);
    expect(screen.getByText("dont 2 de locataires")).toBeTruthy();
    expect(screen.getByText("Louis Petit, BAIL-2026-004")).toBeTruthy();
    expect(screen.getByText("3 h")).toBeTruthy();
    expect(screen.getByText("sur les 30 derniers jours")).toBeTruthy();
    expect(screen.getByRole("tab", { name: /Mandants/ }).textContent).toContain("0");
    expect(screen.getByText("1 à 1 sur 1")).toBeTruthy();
    expect(screen.getByRole("link", { name: "Nouvelle campagne" }).getAttribute("href")).toBe("/campagnes/nouvelle");
    expect(screen.getByRole("link", { name: "Nouveau message" }).getAttribute("href")).toBe("/messages/nouveau");
    expect(screen.getByRole("link", { name: "À répondre, envoyés, archivés" }).getAttribute("href")).toBe("/messages?section=locataires");
    expect(screen.getByRole("link", { name: /Équipe/ }).getAttribute("href")).toBe("/messages/equipe");
  });

  it("filtre par onglet et par recherche côté serveur", async () => {
    const user = userEvent.setup();
    const urls = stubApi();
    renderWith(<ApiMessagesHome />);
    await screen.findByRole("list", { name: "Conversations" });

    await user.click(screen.getByRole("tab", { name: /Non lus/ }));
    await waitFor(() => { expect(urls).toContain(`${EXTERNAL}?tab=unread&page=1&per_page=25`); });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher une conversation" }), "fuite");
    await waitFor(() => { expect(urls).toContain(`${EXTERNAL}?tab=unread&q=fuite&page=1&per_page=25`); });
  });

  it("archive une conversation depuis la ligne", async () => {
    const user = userEvent.setup();
    const urls = stubApi();
    renderWith(<ApiMessagesHome />);

    await user.click(await screen.findByRole("button", { name: "Actions pour Quittance de novembre" }));
    await user.click(await screen.findByRole("menuitem", { name: "Archiver" }));

    await waitFor(() => { expect(urls.writes.some((write) => write.path.startsWith(`${CONVERSATIONS}/${THREAD}`))).toBe(true); });
  });

  it("garde les vues par destinataire sous ?section=locataires", async () => {
    state.search = "section=locataires";
    const urls = stubApi();

    renderWith(<ApiMessagesHome />);

    const nav = await screen.findByRole("navigation", { name: "Types de conversation" });
    await waitFor(() => { expect(urls).toContain(`${CONVERSATIONS}?kind=tenant&tab=all&per_page=25`); });
    expect(within(nav).getByRole("link", { name: /Mandants/ }).getAttribute("href")).toBe("/messages?section=mandants");
    expect(within(nav).getByRole("link", { name: /Locataires/ }).getAttribute("href")).toBe("/messages?section=locataires");
  });

  it("lit les conversations mandants avec ?section=mandants", async () => {
    state.search = "section=mandants";
    const urls = stubApi();

    renderWith(<ApiMessagesHome />);

    await waitFor(() => { expect(urls.some((url) => url.startsWith(`${CONVERSATIONS}?kind=owner`))).toBe(true); });
    expect(urls.some((url) => url.includes("kind=tenant"))).toBe(false);
  });

  it("n'offre aucune entrée externe à un comptable : ni requête, ni section", async () => {
    const urls = stubApi({ role: "accountant" });

    renderWith(<ApiMessagesHome />);

    await waitFor(() => { expect(urls).toContain("/api/v1/me/profiles"); });
    await screen.findByRole("heading", { level: 1 });
    expect(screen.queryByRole("navigation", { name: "Types de conversation" })).toBeNull();
    expect(staffCalls(urls)).toEqual([]);
    expect(urls.some((url) => url.startsWith(EXTERNAL))).toBe(false);
    expect(urls.some((url) => url.startsWith(`${CONVERSATIONS}/unread`))).toBe(false);
  });

  it("garde la boîte interne sous « Équipe », avec la navigation des sections", async () => {
    stubApi();

    renderWith(<ApiTeamInbox />);

    const nav = await screen.findByRole("navigation", { name: "Types de conversation" });
    expect(within(nav).getByRole("link", { name: /Équipe/ }).getAttribute("aria-current")).toBe("page");
  });
});

describe("fil externe de l'agence, branché sur l'API", () => {
  it("lit le fil sous l'organisation, sans mettre de contenu de message dans l'URL", async () => {
    const urls = stubApi();

    renderWith(<ApiThreadScreen id={THREAD} />);

    expect(await screen.findByRole("heading", { level: 1, name: /Awa Koffi/ })).toBeTruthy();
    expect(screen.getByRole("heading", { level: 2, name: "Quittance de novembre" })).toBeTruthy();
    expect(urls).toContain(`${CONVERSATIONS}/${THREAD}`);
    expect(urls.some((url) => url.includes("quittance") || url.includes("Bonjour"))).toBe(false);
  });

  it("montre le contexte du bail, l'intervention du lot et les pièces jointes", async () => {
    const urls = stubApi();

    renderWith(<ApiThreadScreen id={THREAD} />);

    const context = await screen.findByRole("region", { name: "Contexte" });
    expect(await within(context).findByText("Fuite, urgente")).toBeTruthy();
    expect(within(context).getByText(leaseDetail.unit.reference)).toBeTruthy();
    expect(urls.some((url) => url.startsWith(`${INTERVENTIONS}?lease_id=${LEASE}&tab=open`))).toBe(true);
    expect(urls.some((url) => url.startsWith(`${INTERVENTIONS}?unit_id=${leaseDetail.unit.id}&tab=open`))).toBe(true);
    expect(screen.getByRole("link", { name: "Voir l’intervention" }).getAttribute("href")).toBe(`/interventions/${INTERVENTION}`);
    expect(screen.getByRole("link", { name: "Ouvrir le bail" }).getAttribute("href")).toBe(`/baux/${LEASE}`);
    const files = screen.getByRole("region", { name: "Pièces jointes" });
    expect(within(files).getByText("12/11/2026 · 1,4 Mo")).toBeTruthy();
    expect(within(files).getByRole("button", { name: "Ouvrir evier-fuite.jpg" })).toBeTruthy();
    expect(screen.getByRole("textbox", { name: "Votre réponse" }).getAttribute("placeholder")).toContain("le plombier passe lundi");
  });

  it("offre restreindre et retirer à un administrateur", async () => {
    stubApi({ role: "admin" });
    renderWith(<ApiThreadScreen id={THREAD} />);
    expect(await screen.findByRole("button", { name: "Restreindre l’envoi" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Retirer ce message" })).toBeTruthy();
  });

  it("masque la restriction et le retrait d'un message de la contrepartie à un gestionnaire", async () => {
    stubApi({ role: "manager" });
    renderWith(<ApiThreadScreen id={THREAD} />);
    await screen.findByRole("log");
    expect(screen.queryByRole("button", { name: "Restreindre l’envoi" })).toBeNull();
    expect(screen.queryByRole("button", { name: "Retirer ce message" })).toBeNull();
    expect(screen.getByRole("button", { name: "Fermer la conversation" })).toBeTruthy();
  });

  it("refuse un comptable sans aucune requête sur le fil", async () => {
    const urls = stubApi({ role: "accountant" });
    renderWith(<ApiThreadScreen id={THREAD} />);
    expect((await screen.findByRole("alert")).textContent).toContain("Votre rôle ne donne pas accès");
    expect(urls.some((url) => url.startsWith(`${CONVERSATIONS}/${THREAD}`))).toBe(false);
  });
});

describe("nouveau message de l'agence à un locataire ou un mandant", () => {
  it("envoie au locataire choisi, rattaché à son bail, puis ouvre le fil", async () => {
    const user = userEvent.setup();
    const urls = stubApi();
    renderWith(<ApiNewMessage team={false} />);

    await user.click(await screen.findByRole("combobox", { name: /Destinataire/ }));
    await user.click(await screen.findByRole("option", { name: /Awa Koffi, locataire/ }));
    await user.type(screen.getByRole("textbox", { name: "Sujet *" }), "Passage du plombier");
    await user.type(screen.getByRole("textbox", { name: "Message *" }), "Lundi matin.");
    expect(screen.getByText("3 champs obligatoires sur 3 remplis")).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Envoyer" }));

    await waitFor(() => { expect(state.push).toHaveBeenCalledWith(`/messages/fil/${THREAD}`); });
    expect(urls.writes).toHaveLength(1);
    expect(urls.writes[0]?.path).toBe(CONVERSATIONS);
    expect(urls.writes[0]?.body).toMatchObject({ kind: "tenant", party_id: TENANT, lease_id: LEASE, subject: "Passage du plombier", body: "Lundi matin." });
  });

  it("n'envoie rien tant que les champs obligatoires sont vides", async () => {
    const user = userEvent.setup();
    const urls = stubApi();
    renderWith(<ApiNewMessage team={false} />);

    await user.click(await screen.findByRole("button", { name: "Envoyer" }));

    expect(await screen.findByText("Choisissez un destinataire")).toBeTruthy();
    expect(screen.getByText("Saisissez un sujet")).toBeTruthy();
    expect(urls.writes).toEqual([]);
  });

  it("garde l'écriture à un membre de l'équipe", async () => {
    stubApi();
    renderWith(<ApiNewMessage team />);

    expect(await screen.findByRole("form", { name: "Nouveau message" })).toBeTruthy();
    expect(screen.queryByRole("link", { name: "Écrire à un membre de l’équipe" })).toBeNull();
  });
});

describe("ouverture d'une conversation depuis une fiche", () => {
  const target = { kind: "tenant", partyId: TENANT, partyName: "Awa Koffi", links: [{ id: LEASE, label: "Bail BAIL-2026-001" }] } as const;

  it("propose « Écrire » à un gestionnaire, pas à un comptable", async () => {
    stubApi({ role: "manager" });
    const first = renderWith(<StaffWriteButton target={target} />);
    expect(await screen.findByRole("button", { name: "Écrire" })).toBeTruthy();
    first.unmount();

    stubApi({ role: "accountant" });
    renderWith(<StaffWriteButton target={target} />);
    await waitFor(() => { expect(screen.queryByRole("button", { name: "Écrire" })).toBeNull(); });
  });

  it("fournit le bouton « Écrire » aux fiches locataire et bail par la navigation de gestion, avec le bail de la fiche", async () => {
    stubApi();
    const Probe = bindLot(function Probe() {
      return <>{useGestionNavigation().writeToTenant?.({ partyId: TENANT, partyName: "Awa Koffi", leases: [{ id: LEASE, label: "Bail BAIL-2026-001" }], defaultLeaseId: LEASE })}</>;
    });
    renderWith(<Probe />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: "Écrire" }));

    expect(await screen.findByRole("dialog", { name: "Écrire à Awa Koffi" })).toBeTruthy();
    expect(screen.getByDisplayValue("Bail BAIL-2026-001")).toBeTruthy();
  });
});
