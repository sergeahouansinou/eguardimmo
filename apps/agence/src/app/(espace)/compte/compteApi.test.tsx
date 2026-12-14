import { OrganizationGate } from "@eguardimmo/shell";
import { ACCOUNT_IDS, devicesResponse, meResponse, securityResponse } from "@eguardimmo/shell/account/fixtures";
import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import ComptePage from "./page";
import SecuritePage from "./securite/page";

const state = vi.hoisted((): { mode: "demo" | "api" } => ({ mode: "api" }));

vi.mock("@/lib/env", () => ({
  get dataSource() {
    return state.mode;
  },
}));

vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: React.ReactNode }) => (
    <a href={href} {...props}>
      {children}
    </a>
  ),
}));

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn(), back: vi.fn(), prefetch: vi.fn() }),
  useSearchParams: () => new URLSearchParams(),
  usePathname: () => "/compte",
}));

const ORG = ACCOUNT_IDS.organization;
const org = (path = "") => `/api/v1/org/${ORG}${path}`;
const FORBIDDEN = ["Sophie Delmas", "Cabinet Delmas"];

const member = (changes: Record<string, unknown> = {}) => ({
  id: "01a1e544-0000-7000-8000-0000000000b1",
  first_name: "Jeanne",
  last_name: "Martin",
  role: "owner",
  status: "active",
  two_factor: "disabled",
  joined_at: "2026-11-01T09:00:00+00:00",
  self: true,
  civility: "mrs",
  job_title: "Gérante",
  ...changes,
});

interface Call {
  method: string;
  path: string;
  body: unknown;
}

function stubFetch({ role = "owner", required = false, extra = {} }: { role?: string; required?: boolean; extra?: Record<string, unknown> } = {}) {
  const routes: Record<string, unknown> = {
    "/api/v1/me/profiles": { data: [{ space: "organization", label: "Agence Les Tilleuls", meta: { organization: ORG, kind: "agency", role } }] },
    "/api/v1/me": meResponse,
    "/api/v1/me/security": securityResponse,
    "/api/v1/me/devices": devicesResponse,
    "/api/v1/me/sign-in-activity": { data: { failed_attempts: 3, last_new_device_at: "2026-12-02T08:30:00+00:00", password_changed_at: "2026-09-02T10:00:00+00:00" } },
    [org()]: { data: { id: ORG, timezone: "Europe/Paris" } },
    [org("/members")]: { data: [member({ role })], meta: { two_factor_required: required, seat_limit: null } },
    [`PATCH ${org("/profile")}`]: { data: member() },
    [`PUT ${org("/security")}`]: { data: {} },
    ...extra,
  };
  const calls: Call[] = [];
  vi.stubGlobal(
    "fetch",
    vi.fn<typeof fetch>((input, init) => {
      const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.href : input.url);
      const method = init?.method ?? "GET";
      calls.push({ method, path: url.pathname, body: typeof init?.body === "string" ? (JSON.parse(init.body) as unknown) : null });
      const body = routes[`${method} ${url.pathname}`] ?? routes[url.pathname];
      return Promise.resolve(new Response(JSON.stringify(body ?? {}), { status: body === undefined ? 500 : 200, headers: { "Content-Type": "application/json" } }));
    }),
  );
  return calls;
}

function renderInGate(page: React.ReactNode) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={client}>
      <TooltipProvider>
        <ToastProvider>
          <OrganizationGate apiUrl="http://api.test" authUrl="http://localhost:3040" kind="agency">
            {page}
          </OrganizationGate>
        </ToastProvider>
      </TooltipProvider>
    </QueryClientProvider>,
  );
}

const section = (name: string) => screen.findByRole("region", { name });

beforeEach(() => {
  state.mode = "api";
});

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("Mon profil en mode api", () => {
  it("lit la fiche, les coordonnées et le rôle du serveur, sans donnée de démonstration ni écriture", async () => {
    const calls = stubFetch();

    renderInGate(<ComptePage />);

    expect((await screen.findByRole<HTMLInputElement>("textbox", { name: "Prénom *" })).value).toBe("Jeanne");
    expect(screen.getByRole<HTMLInputElement>("textbox", { name: "Fonction" }).value).toBe("Gérante");
    expect(await screen.findByText("jeanne@exemple.fr")).toBeTruthy();
    expect(within(await section("Rôle")).getByText("01/11/2026")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Enregistrer" }).hasAttribute("disabled")).toBe(true);
    for (const text of FORBIDDEN) expect(document.body.textContent).not.toContain(text);
    expect(calls.every((call) => call.method === "GET")).toBe(true);
  });

  it("enregistre sa propre fiche avec les noms de champs du serveur", async () => {
    const calls = stubFetch({ role: "accountant" });

    renderInGate(<ComptePage />);
    const title = await screen.findByRole("textbox", { name: "Fonction" });
    await userEvent.clear(title);
    await userEvent.click(screen.getByRole("button", { name: "Enregistrer" }));

    await waitFor(() => { expect(calls.filter((call) => call.method === "PATCH")).toHaveLength(1); });
    expect(calls.find((call) => call.method === "PATCH")).toEqual({ method: "PATCH", path: org("/profile"), body: { first_name: "Jeanne", last_name: "Martin", civility: "mrs", job_title: null } });
    expect(await screen.findByText("Profil enregistré")).toBeTruthy();
  });

  it("annonce une fiche illisible au lieu d'un formulaire vide", async () => {
    stubFetch({ extra: { [org("/members")]: undefined } });

    renderInGate(<ComptePage />);

    expect(await screen.findByText("Votre fiche n’a pas pu être chargée")).toBeTruthy();
    expect(screen.queryByRole("textbox", { name: "Prénom *" })).toBeNull();
  });
});

describe("Sécurité en mode api", () => {
  it("résume les règles, la connexion, le journal et les appareils du serveur", async () => {
    stubFetch({ required: true });

    renderInGate(<SecuritePage />);

    const rules = await section("Règles de l’agence");
    expect(await within(rules).findByText("0 collaborateur sur 1 l’a activée")).toBeTruthy();
    expect(within(rules).getByText(/Jeanne Martin n’a pas encore activé/)).toBeTruthy();
    expect(within(rules).getByRole("link", { name: "Voir l’équipe" }).getAttribute("href")).toBe("/equipe");
    const connection = await section("Ma connexion");
    expect(await within(connection).findByText("jeanne@exemple.fr")).toBeTruthy();
    expect(within(connection).getByRole("link", { name: /Modifier l’adresse e-mail/ }).getAttribute("href")).toBe("http://localhost:3040/compte/securite");
    expect(await within(connection).findByText("Modifié le 02/09/2026")).toBeTruthy();
    expect(await within(connection).findByText("Non activée")).toBeTruthy();
    const log = await section("Journal de connexion");
    expect(await within(log).findByText("3")).toBeTruthy();
    expect(within(log).getByText("02/12/2026")).toBeTruthy();
    expect(await screen.findByRole("button", { name: "Révoquer Pixel 9" })).toBeTruthy();
    for (const text of FORBIDDEN) expect(document.body.textContent).not.toContain(text);
  });

  it("laisse le titulaire exiger la double authentification", async () => {
    const calls = stubFetch();

    renderInGate(<SecuritePage />);
    await userEvent.click(await screen.findByRole("switch", { name: "Double authentification obligatoire" }));
    await userEvent.click(screen.getByRole("button", { name: "Enregistrer" }));

    await waitFor(() => { expect(calls.filter((call) => call.method === "PUT")).toHaveLength(1); });
    expect(calls.find((call) => call.method === "PUT")).toEqual({ method: "PUT", path: org("/security"), body: { two_factor_required: true } });
  });

  it("ne propose aucune écriture à un gestionnaire, et dit « non vérifiable » quand le journal échoue", async () => {
    stubFetch({ role: "manager", extra: { "/api/v1/me/sign-in-activity": undefined } });

    renderInGate(<SecuritePage />);

    expect(await screen.findByText("Facultative")).toBeTruthy();
    expect(screen.queryByRole("switch")).toBeNull();
    expect(screen.queryByRole("button", { name: "Enregistrer" })).toBeNull();
    expect((await within(await section("Journal de connexion")).findAllByText("Non vérifiable pour le moment")).length).toBeGreaterThan(0);
  });
});
