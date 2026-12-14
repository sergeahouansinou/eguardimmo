import { createApiClient } from "@eguardimmo/api";
import { NotificationsApiProvider, ShellSourceProvider } from "@eguardimmo/shell";
import { preferencesStaff, preferencesStaffSaved } from "@eguardimmo/shell/notifications/fixtures";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../test/axe";
import { PreferencesApi } from "./PreferencesApi";

vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: React.ReactNode }) => (
    <a href={href} {...props}>
      {children}
    </a>
  ),
}));

const GET = "GET /api/v1/notifications/preferences";
const PUT = "PUT /api/v1/notifications/preferences";

interface Reply {
  status?: number;
  body: unknown;
}

function stubApi(routes: Record<string, Reply>) {
  const calls: { key: string; body: unknown }[] = [];
  vi.stubGlobal(
    "fetch",
    vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
      const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.href : input.url);
      if (url.pathname === "/sanctum/csrf-cookie") return Promise.resolve(new Response(null, { status: 204 }));
      const key = `${init?.method ?? "GET"} ${url.pathname}`;
      calls.push({ key, body: typeof init?.body === "string" ? JSON.parse(init.body) : null });
      const reply = routes[key];
      if (reply === undefined) return Promise.reject(new Error(`Appel inattendu : ${key}`));
      const status = reply.status ?? 200;
      return Promise.resolve(
        new Response(JSON.stringify(reply.body), { status, headers: { "Content-Type": status >= 400 ? "application/problem+json" : "application/json" } }),
      );
    }),
  );
  return { puts: () => calls.filter((call) => call.key === PUT) };
}

const shellSource = {
  shell: () => Promise.resolve({ user: { firstName: "Marc", fullName: "Marc Chevalier", initials: "MC", email: "marc@example.test" }, workspace: { name: "Agence", role: "owner" }, counts: {}, notifications: [] }),
  markAllNotificationsRead: () => Promise.resolve(),
};

function renderPage() {
  const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const user = userEvent.setup();
  const view = render(
    <QueryClientProvider client={queryClient}>
      <NotificationsApiProvider client={createApiClient({ baseUrl: "http://api.test" })} organizationId="01a1ee5a-0b9c-728d-8775-faf0fdebd2c4">
        <ShellSourceProvider source={shellSource}>
          <PreferencesApi />
        </ShellSourceProvider>
      </NotificationsApiProvider>
    </QueryClientProvider>,
  );
  return { ...view, user };
}

const saveButton = () => screen.getByRole("button", { name: "Enregistrer" });
const cancelButton = () => screen.getByRole("button", { name: "Annuler" });

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("préférences de notification de l'agence en mode api", () => {
  it("reprend le cadre des réglages : fil d'Ariane, sections, sous-titre et actions en tête", async () => {
    stubApi({ [GET]: { body: preferencesStaff } });

    const { container } = renderPage();

    await screen.findByRole("switch", { name: "Loyer impayé, E-mail" });
    expect(screen.getByText("Choisissez les événements qui vous alertent, et par quel canal.")).toBeTruthy();
    const crumbs = screen.getByRole("navigation", { name: "Fil d’Ariane" });
    expect(within(crumbs).getByText("Réglages")).toBeTruthy();
    expect(within(crumbs).getByText("Notifications")).toBeTruthy();
    const sections = screen.getByRole("navigation", { name: "Sections des réglages" });
    expect(within(sections).getByRole("link", { name: "Notifications" }).getAttribute("aria-current")).toBe("page");
    expect(within(sections).getByRole("link", { name: "Sécurité" }).getAttribute("href")).toBe("/compte/securite");
    expect(saveButton().hasAttribute("disabled")).toBe(true);
    expect(cancelButton().hasAttribute("disabled")).toBe(true);
    expect(screen.getByRole("region", { name: "Finances" })).toBeTruthy();
    expect(screen.getByRole("link", { name: "Voir toutes les notifications" }).getAttribute("href")).toBe("/notifications");
    expect(container.querySelectorAll("form")).toHaveLength(1);
    await expectNoA11yViolations(container);
  });

  it("range les événements comme la maquette, avec leur description et les canaux", async () => {
    stubApi({ [GET]: { body: preferencesStaff } });

    renderPage();

    await screen.findByRole("switch", { name: "Loyer impayé, E-mail" });
    const groups = screen.getAllByRole("region").map((region) => region.getAttribute("aria-label"));
    expect(groups.slice(0, 2)).toEqual(["Finances", "Mandats et conformité"]);
    expect(groups).toContain("Baux");
    const finances = within(screen.getByRole("region", { name: "Finances" })).getAllByRole("listitem");
    expect(finances[0]?.textContent).toContain("Loyer impayéQuand une échéance de loyer n’est pas soldée à sa date");
    expect(finances[1]?.textContent).toContain("Encaissement reçu");
    const channels = screen.getByRole("complementary", { name: "Canaux" });
    expect(within(channels).getAllByRole("listitem")).toHaveLength(3);
    expect(await within(channels).findByText("marc@example.test")).toBeTruthy();
    expect(within(channels).queryByRole("switch")).toBeNull();
  });

  it("enregistre depuis l'en-tête uniquement la valeur modifiée, puis confirme", async () => {
    const api = stubApi({ [GET]: { body: preferencesStaff }, [PUT]: { body: preferencesStaffSaved } });

    const { user } = renderPage();

    await user.click(await screen.findByRole("switch", { name: "Loyer impayé, E-mail" }));
    expect(saveButton().hasAttribute("disabled")).toBe(false);
    await user.click(saveButton());

    expect(await screen.findByText("Préférences enregistrées.")).toBeTruthy();
    expect(api.puts().map((call) => call.body)).toEqual([{ preferences: [{ type: "rent.overdue", channel: "email", enabled: false }] }]);
    expect(saveButton().hasAttribute("disabled")).toBe(true);
  });

  it("annule depuis l'en-tête sans appeler le serveur", async () => {
    const api = stubApi({ [GET]: { body: preferencesStaff } });

    const { user } = renderPage();

    const toggle = await screen.findByRole("switch", { name: "Loyer impayé, Application" });
    await user.click(toggle);
    expect(toggle.getAttribute("aria-checked")).toBe("false");
    await user.click(cancelButton());

    expect(toggle.getAttribute("aria-checked")).toBe("true");
    expect(saveButton().hasAttribute("disabled")).toBe(true);
    expect(api.puts()).toHaveLength(0);
  });

  it("garde le cadre, sans actions, quand le chargement échoue", async () => {
    stubApi({ [GET]: { status: 401, body: { type: "about:blank", title: "Unauthenticated", status: 401 } } });

    renderPage();

    expect(await screen.findByText("Les préférences n’ont pas pu être chargées")).toBeTruthy();
    expect(screen.getByRole("navigation", { name: "Sections des réglages" })).toBeTruthy();
    expect(screen.queryByRole("button", { name: "Enregistrer" })).toBeNull();
    expect(screen.queryAllByRole("switch")).toHaveLength(0);
  });
});
