import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../test/axe";
import AnnoncesRoute from "@/app/(espace)/annonces/page";
import { Providers } from "@/app/providers";

const ORG = "01934f6e-0000-7000-8000-00000000000b";
const overview = `/api/v1/org/${ORG}/listings/overview`;

const download = vi.hoisted(() => vi.fn<(name: string, content: string) => void>());
vi.mock("@/lib/csv", async (original) => ({ ...(await original<typeof import("@/lib/csv")>()), downloadCsv: download }));

vi.mock("@/lib/env", () => ({
  dataSource: "api",
  apiEnv: () => ({ NEXT_PUBLIC_API_URL: "https://api.test", NEXT_PUBLIC_AUTH_URL: "https://auth.test", NEXT_PUBLIC_DATA_SOURCE: "api" }),
}));

vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: ReactNode }) => (
    <a href={href} {...props}>
      {children}
    </a>
  ),
}));

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn(), back: vi.fn(), prefetch: vi.fn() }),
  useSearchParams: () => new URLSearchParams(),
  usePathname: () => "/annonces",
}));

const city = "01a1e9ab-9bb8-7000-8000-000000000901";
const published = {
  id: "01a1e9ab-9bb8-7000-8000-000000000801",
  public_ref: "n01c4t8w3kq5z",
  kind: "long_term",
  category: "apartment",
  status: "published",
  title: "T2 lumineux",
  description: null,
  city: { slug: "lyon", name: "Lyon", postal_code: "69002" },
  city_id: city,
  neighbourhood: "Bellecour",
  price: { amount: 69000, currency: "EUR" },
  price_unit: "month",
  deposit: null,
  capacity: 2,
  area_m2: 45,
  rooms: 2,
  amenities: [],
  min_nights: 1,
  cancellation_policy: "moderate",
  published_at: "2026-11-02T09:00:00+00:00",
  missing_for_publication: [],
  lock_version: 1,
  leads: { total: 9, new: 2 },
};
const draft = { ...published, id: "01a1e9ab-9bb8-7000-8000-000000000802", title: "Studio meublé", status: "draft", price: null, published_at: null, missing_for_publication: ["price_minor"], leads: { total: 0, new: 0 } };

const payload = (data: unknown[] = [published, draft]) => ({
  data,
  meta: { page: 1, per_page: 25, total: data.length, last_page: 1, as_of: "2026-12-14" },
  counts: { all: 4, published: 2, draft: 1, archived: 1 },
  kpis: { published: 2, drafts: 1, leads_this_month: 14, leads_new: 3 },
  facets: { cities: [{ id: city, label: "Lyon" }] },
});

function stubApi(answer: (url: URL) => { status?: number; body: unknown } = () => ({ body: payload() })) {
  const calls: URL[] = [];
  const fetchMock = vi.fn<typeof fetch>((input) => {
    const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.toString() : input.url);
    calls.push(url);
    const reply =
      url.pathname === "/api/v1/me/profiles"
        ? { body: { data: [{ space: "organization", label: "Agence Soleil", meta: { organization: ORG, kind: "agency", role: "owner" } }] } }
        : url.pathname === overview
          ? answer(url)
          : { status: 500, body: { type: "about:blank", title: "Route non prévue", status: 500, code: "server_error" } };
    return Promise.resolve(new Response(JSON.stringify(reply.body), { status: reply.status ?? 200, headers: { "Content-Type": "application/json" } }));
  });
  vi.stubGlobal("fetch", fetchMock);
  return calls;
}

const renderPage = () =>
  render(
    <Providers>
      <TooltipProvider>
        <ToastProvider>
          <AnnoncesRoute />
        </ToastProvider>
      </TooltipProvider>
    </Providers>,
  );

const table = () => screen.findByRole("table", { name: "Annonces de l’agence" });
const sent = (calls: URL[], key: string, value: string) =>
  waitFor(() => { expect(calls.some((url) => url.pathname === overview && url.searchParams.get(key) === value)).toBe(true); });

afterEach(() => {
  vi.unstubAllGlobals();
  download.mockClear();
});

describe("Annonces de l'agence en mode api", () => {
  it("reprend la planche : compteurs, indicateurs, demandes reçues et brouillons", async () => {
    const calls = stubApi();
    const { container } = renderPage();
    const grid = await table();

    expect(screen.getByRole("heading", { level: 1 }).textContent).toBe("Annonces4");
    expect(screen.getAllByRole("tab").map((tab) => tab.textContent)).toEqual(["Toutes4", "Publiées2", "Brouillons1", "Archivées1"]);
    expect(within(grid).getByText("9 demandes, dont 2 nouvelles")).toBeTruthy();
    expect(within(grid).getByText("690,00 € par mois")).toBeTruthy();
    expect(within(grid).getByText("À compléter : le prix")).toBeTruthy();
    expect(document.body.textContent).toContain("ce mois-ci, 3 à traiter");
    expect(document.body.textContent).not.toContain("Visites prévues");
    expect(screen.getByRole("link", { name: "Nouvelle annonce" }).getAttribute("href")).toBe("/annonces/nouvelle");
    expect(Object.fromEntries(calls.find((url) => url.pathname === overview)?.searchParams ?? [])).toEqual({ view: "all", sort: "created_at", direction: "desc", page: "1", per_page: "25" });
    await expectNoA11yViolations(container);
  });

  it("filtre par indicateur, recherche, ville, loyer et tri côté serveur", async () => {
    const calls = stubApi();
    renderPage();
    const grid = await table();

    await userEvent.click(screen.getByRole("button", { name: /^Brouillons/ }));
    await sent(calls, "view", "draft");
    await userEvent.click(within(await table()).getByRole("button", { name: "Loyer" }));
    await sent(calls, "sort", "price_minor");
    await userEvent.click(screen.getByRole("button", { name: "Ville ou quartier" }));
    await userEvent.click(await screen.findByRole("checkbox", { name: "Lyon" }));
    await sent(calls, "city_id", city);
    await userEvent.keyboard("{Escape}");
    await userEvent.click(screen.getAllByRole("button", { name: "Loyer" })[0] ?? grid);
    await userEvent.type(await screen.findByRole("textbox", { name: "Loyer maximum" }), "700");
    await sent(calls, "price_max", "70000");
    await userEvent.keyboard("{Escape}");
    await userEvent.type(screen.getByRole("searchbox", { name: "Rechercher une annonce" }), "lyon");
    await sent(calls, "q", "lyon");
  });

  it("exporte en CSV les annonces filtrées", async () => {
    stubApi();
    renderPage();
    await table();

    await userEvent.click(screen.getByRole("button", { name: "Exporter" }));

    await waitFor(() => { expect(download).toHaveBeenCalledTimes(1); });
    expect(download.mock.calls[0]?.[1]).toContain("T2 lumineux");
  });

  it("signale l'échec sans annonce de démonstration puis recharge", async () => {
    let attempts = 0;
    stubApi(() => {
      attempts += 1;
      return attempts === 1 ? { status: 403, body: { type: "about:blank", title: "Action réservée", status: 403, code: "role_forbidden" } } : { body: payload() };
    });
    renderPage();

    expect(await screen.findByText("Les annonces n’ont pas pu être chargées")).toBeTruthy();
    expect(screen.queryByRole("table")).toBeNull();
    expect(document.body.textContent).not.toContain("T3 familial avec balcon");
    await userEvent.click(screen.getByRole("button", { name: "Réessayer" }));
    expect(await table()).toBeTruthy();
  });
});
