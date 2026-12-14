import { HelpPage, MessagerieProvider, agenceApiProfile, agenceProfile, createDemoMessagerieSource } from "@eguardimmo/messagerie";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, screen, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { expectNoA11yViolations } from "../../test/axe";
import { agenceHelpCenter } from "./aide";
import { apiMessagerieRoutes } from "./messagerie";

function renderAide(profile = agenceApiProfile) {
  const source = { ...createDemoMessagerieSource({ space: "agence", now: () => new Date("2026-12-14T10:00:00+01:00") }), helpCenter: () => Promise.resolve(agenceHelpCenter) };
  return render(
    <QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}>
      <MessagerieProvider source={source} profile={profile} routes={apiMessagerieRoutes} Link={({ children, ...props }) => <a {...props}>{children}</a>} navigate={() => undefined}>
        <HelpPage />
      </MessagerieProvider>
    </QueryClientProvider>,
  );
}

describe("écran Aide de l'agence en mode api", () => {
  it("affiche le fil d'Ariane, déplie la première réponse et propose support et ressources", async () => {
    const { container } = renderAide();

    const first = await screen.findByRole("button", { name: "Comment créer un nouveau mandat ?" });
    expect(first.getAttribute("aria-expanded")).toBe("true");
    expect(screen.getByRole("button", { name: "Comment renouveler un mandat qui expire ?" }).getAttribute("aria-expanded")).toBe("false");
    const crumbs = screen.getByRole("navigation", { name: "Fil d’Ariane" });
    expect(within(crumbs).getByRole("link", { name: "Compte" }).getAttribute("href")).toBe("/compte");
    const aside = screen.getByRole("complementary", { name: "Nous contacter" });
    expect(within(aside).getByRole("heading", { name: "Contacter le support" })).toBeTruthy();
    expect(within(aside).getByRole("button", { name: "Écrire au support" })).toBeTruthy();
    expect(within(aside).getByRole("link", { name: /Calendrier des obligations/ }).getAttribute("href")).toBe("/conformite");
    expect(screen.queryByRole("button", { name: "Demander un rappel" })).toBeNull();
    await expectNoA11yViolations(container);
  });

  it("laisse l'aide de démonstration repliée", async () => {
    renderAide(agenceProfile);

    const first = await screen.findByRole("button", { name: "Comment créer un nouveau mandat ?" });
    expect(first.getAttribute("aria-expanded")).toBe("false");
  });
});
