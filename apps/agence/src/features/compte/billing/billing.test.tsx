import { OrganizationGate } from "@eguardimmo/shell";
import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../../test/axe";
import { resetNavigation } from "../../../../test/navigation";
import { ORG, mockApi, orgPath, problem } from "../../portefeuille/api/testing";
import type { MockRoute } from "../../portefeuille/api/testing";
import { BillingScreen } from "./BillingScreen";
import { checkout, invoices, plans, portal, subscriptionActive, subscriptionCancelling, subscriptionTrialing, usageFree } from "./responses.fixtures";

const stripe = vi.hoisted(() => ({ keys: [] as string[], secrets: [] as string[] }));

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());
vi.mock("@stripe/stripe-js", () => ({
  loadStripe: (key: string) => {
    stripe.keys.push(key);
    return Promise.resolve({});
  },
}));
vi.mock("@stripe/react-stripe-js", async () => {
  const { useEffect, useState } = await import("react");
  return {
    EmbeddedCheckoutProvider: ({ options, children }: { options: { fetchClientSecret: () => Promise<string>; onComplete?: () => void }; children: ReactNode }) => {
      const [secret, setSecret] = useState<string | null>(null);
      useEffect(() => {
        void options.fetchClientSecret().then((value) => {
          stripe.secrets.push(value);
          setSecret(value);
        });
      }, [options]);
      return secret ? (
        <div data-testid="stripe-checkout">
          {children}
          <button type="button" onClick={options.onComplete}>
            Payer (Stripe simulé)
          </button>
        </div>
      ) : null;
    },
    EmbeddedCheckout: () => <p>Formulaire Stripe</p>,
  };
});

const BASE = orgPath("/subscription");

function renderBilling(routes: Record<string, MockRoute> = {}, role = "owner") {
  const api = mockApi({
    "GET /sanctum/csrf-cookie": { status: 204 },
    "GET /api/v1/me/profiles": { body: { data: [{ space: "organization", label: "Agence Soleil", meta: { organization: ORG, kind: "agency", role } }] } },
    [`GET ${BASE}`]: { body: subscriptionTrialing },
    [`GET ${BASE}/plans`]: { body: plans },
    [`GET ${BASE}/invoices`]: { body: { data: [] } },
    [`GET ${BASE}/usage`]: { body: usageFree },
    ...routes,
  });
  vi.stubGlobal("fetch", api.fetchImpl);
  const navigate = vi.fn();
  const client = new QueryClient({ defaultOptions: { queries: { retry: false, retryDelay: 0 }, mutations: { retry: false } } });
  const user = userEvent.setup();
  const view = render(
    <QueryClientProvider client={client}>
      <TooltipProvider>
        <ToastProvider>
          <OrganizationGate apiUrl="https://api.test" authUrl="https://auth.test" kind="agency">
            <BillingScreen navigate={navigate} />
          </OrganizationGate>
        </ToastProvider>
      </TooltipProvider>
    </QueryClientProvider>,
  );
  return { ...api, ...view, user, navigate };
}

const planCard = async (name: string) => screen.findByRole("region", { name: `Formule ${name}` });

beforeEach(() => {
  resetNavigation();
  stripe.keys.length = 0;
  stripe.secrets.length = 0;
});

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

describe("abonnement de l’agence relié à l’API", () => {
  it("affiche l’essai et les formules hors taxes dans la devise de l’abonnement", async () => {
    const view = renderBilling();

    const actuelle = await screen.findByRole("region", { name: "Formule actuelle" });
    expect(within(actuelle).getByText("Essai gratuit")).toBeTruthy();
    expect(within(actuelle).getByText("Fin de l’essai le 27/12/2026")).toBeTruthy();
    expect(within(actuelle).getByText("Formule Gratuit")).toBeTruthy();
    expect(within(await planCard("Silver")).getByText(/4,90\s€ HT par mois/)).toBeTruthy();
    expect(within(await planCard("Gold")).getByText(/10,90\s€ HT par mois/)).toBeTruthy();
    expect(within(await planCard("Gratuit")).getByText("Formule actuelle")).toBeTruthy();
    expect(within(await planCard("Silver")).getByText("500 Mo d’espace")).toBeTruthy();

    await view.user.click(await screen.findByRole("radio", { name: "Annuel, 1 mois offerts" }));
    expect(within(await planCard("Gold")).getByText(/118,00\s€ HT par an|118\s€ HT par an/)).toBeTruthy();
    expect(within(await planCard("Gold")).getByText("1 mois offerts")).toBeTruthy();
    await expectNoA11yViolations(view.container);
  });

  it("ouvre le paiement Stripe intégré de la formule choisie puis rafraîchit l’abonnement", async () => {
    const view = renderBilling({ [`POST ${BASE}/checkout`]: { body: checkout } });

    await view.user.click(await screen.findByRole("radio", { name: "Annuel, 1 mois offerts" }));
    await view.user.click(within(await planCard("Silver")).getByRole("button", { name: "Passer à Silver" }));

    const fenetre = await screen.findByRole("dialog", { name: "Payer la formule Silver" });
    expect(await within(fenetre).findByText("Formulaire Stripe")).toBeTruthy();
    expect(view.callsTo("POST", `${BASE}/checkout`)[0]?.body).toEqual({ plan: "silver", interval: "year" });
    expect(stripe.keys).toEqual(["pk_test_eguardimmo"]);
    expect(stripe.secrets).toEqual(["cs_test_a1b2c3_secret_fixture"]);

    const lectures = view.callsTo("GET", BASE).length;
    await view.user.click(within(fenetre).getByRole("button", { name: "Payer (Stripe simulé)" }));
    expect(await screen.findByText("Paiement reçu")).toBeTruthy();
    await waitFor(() => {
      expect(view.callsTo("GET", BASE).length).toBeGreaterThan(lectures);
    });
    expect(screen.queryByRole("dialog", { name: "Payer la formule Silver" })).toBeNull();
  });

  it("demande le code de double authentification puis rejoue l’ouverture du paiement", async () => {
    let tentatives = 0;
    const view = renderBilling({
      [`POST ${BASE}/checkout`]: () => (++tentatives === 1 ? problem(403, "reauthentication_required", "Confirmez votre identité pour continuer.") : { body: checkout }),
      "POST /auth/reauthenticate/two-factor": { status: 204 },
    });

    await view.user.click(within(await planCard("Gold")).getByRole("button", { name: "Passer à Gold" }));
    await view.user.type(await screen.findByLabelText(/Code de double authentification/), "123456");
    await view.user.click(screen.getByRole("button", { name: "Confirmer" }));

    expect(await screen.findByText("Formulaire Stripe")).toBeTruthy();
    expect(view.callsTo("POST", "/auth/reauthenticate/two-factor")[0]?.body).toEqual({ code: "123456" });
    expect(view.callsTo("POST", `${BASE}/checkout`)).toHaveLength(2);
  });

  it("explique un paiement refusé par l’API sans ouvrir Stripe", async () => {
    const view = renderBilling({
      [`POST ${BASE}/checkout`]: problem(409, "billing_currency_unsupported", "Le paiement en ligne de l'abonnement n'est pas encore disponible dans la devise de votre organisation."),
    });

    await view.user.click(within(await planCard("Silver")).getByRole("button", { name: "Passer à Silver" }));

    const fenetre = await screen.findByRole("dialog", { name: "Payer la formule Silver" });
    expect(await within(fenetre).findByText(/pas encore disponible dans la devise/)).toBeTruthy();
    expect(stripe.keys).toEqual([]);
  });

  it("change de formule payante avec confirmation du prorata", async () => {
    const view = renderBilling({
      [`GET ${BASE}`]: { body: subscriptionActive },
      [`POST ${BASE}/change`]: { body: { data: { ...subscriptionActive.data, plan: { code: "gold", name: "Gold" } } } },
    });

    await view.user.click(within(await planCard("Gold")).getByRole("button", { name: "Passer à Gold" }));
    const fenetre = await screen.findByRole("dialog", { name: "Passer à la formule Gold ?" });
    await view.user.click(within(fenetre).getByRole("button", { name: "Passer à Gold" }));

    expect(await screen.findByText("Formule Gold active")).toBeTruthy();
    expect(view.callsTo("POST", `${BASE}/change`)[0]?.body).toEqual({ plan: "gold", interval: "month" });
    expect(view.callsTo("POST", `${BASE}/checkout`)).toHaveLength(0);
    expect(within(screen.getByRole("region", { name: "Formule actuelle" })).getByText("Formule Gold, mensuelle")).toBeTruthy();
  });

  it("guide le choix de formule en deux étapes : formules puis paiement, avec retour possible", async () => {
    const view = renderBilling({ [`POST ${BASE}/checkout`]: { body: checkout } });

    await view.user.click(await screen.findByRole("button", { name: "Changer de formule" }));
    const choix = await screen.findByRole("dialog", { name: "Changer de formule" });
    expect(within(choix).getByText("Formule actuelle : Gratuit · Agence Soleil")).toBeTruthy();
    expect(within(choix).getByRole("radio", { name: "Annuel, 1 mois offerts" })).toBeTruthy();
    expect(within(choix).getByRole("listitem", { current: "step" }).textContent).toContain("Formule");
    const gold = within(choix).getByRole("radio", { name: "Formule Gold" });
    expect(gold.getAttribute("aria-checked")).toBe("true");
    expect(gold.textContent).toContain("Recommandé");
    expect(gold.textContent).toMatch(/soit 9,83\s€ HT par mois, au lieu de 10,90\s€/);
    expect(gold.textContent).toContain("Gold sélectionné");
    expect(within(choix).getByRole("radio", { name: "Formule Gratuit" }).textContent).toContain("Votre formule");
    expect(within(choix).getByRole("radio", { name: "Formule Gratuit" }).hasAttribute("disabled")).toBe(true);

    await view.user.click(within(choix).getByRole("radio", { name: "Formule Silver" }));
    await view.user.click(within(choix).getByRole("button", { name: "Continuer vers le paiement" }));

    const paiement = await screen.findByRole("dialog", { name: "Payer la formule Silver" });
    expect(within(paiement).getByRole("listitem", { current: "step" }).textContent).toContain("Paiement");
    expect(await within(paiement).findByText("Formulaire Stripe")).toBeTruthy();
    expect(view.callsTo("POST", `${BASE}/checkout`)[0]?.body).toEqual({ plan: "silver", interval: "year" });

    await view.user.click(within(paiement).getByRole("button", { name: "Revenir aux formules" }));
    expect(await screen.findByRole("dialog", { name: "Changer de formule" })).toBeTruthy();
    expect(screen.queryByRole("dialog", { name: "Payer la formule Silver" })).toBeNull();
  });

  it("confirme le changement d’une formule payante depuis la fenêtre de choix sans passer par Stripe", async () => {
    const view = renderBilling({
      [`GET ${BASE}`]: { body: subscriptionActive },
      [`POST ${BASE}/change`]: { body: { data: { ...subscriptionActive.data, plan: { code: "gold", name: "Gold" } } } },
    });

    await view.user.click(await screen.findByRole("button", { name: "Changer de formule" }));
    const choix = await screen.findByRole("dialog", { name: "Changer de formule" });
    await view.user.click(within(choix).getByRole("button", { name: "Confirmer le changement" }));

    expect(await screen.findByText("Formule Gold active")).toBeTruthy();
    expect(view.callsTo("POST", `${BASE}/change`)[0]?.body).toEqual({ plan: "gold", interval: subscriptionActive.data.billing_interval });
    expect(view.callsTo("POST", `${BASE}/checkout`)).toHaveLength(0);
    expect(screen.queryByRole("dialog", { name: "Changer de formule" })).toBeNull();
  });

  it("n’offre pas le bouton « Changer de formule » à un gestionnaire", async () => {
    renderBilling({}, "manager");
    await screen.findByRole("region", { name: "Formule actuelle" });
    expect(screen.queryByRole("button", { name: "Changer de formule" })).toBeNull();
  });

  it("affiche l’utilisation de chaque quota avec une barre quand il y a une limite", async () => {
    const view = renderBilling();
    const carte = await screen.findByRole("region", { name: "Utilisation" });
    const ligne = async (label: string) => (await within(carte).findByText(label)).closest("li");
    expect((await ligne("Biens"))?.textContent).toBe("Biens0 / 1");
    expect((await ligne("Collaborateurs"))?.textContent).toBe("Collaborateurs1 / 1");
    expect((await ligne("Documents"))?.textContent).toBe("Documents0 Mo / 50 Mo");
    expect(within(carte).getByRole("img", { name: "Collaborateurs : 100 % utilisé" })).toBeTruthy();
    expect(within(carte).queryByText("Signatures électroniques")).toBeNull();
    await expectNoA11yViolations(view.container);
  });

  it("affiche « illimité » sans barre quand le plan n’a pas de limite", async () => {
    renderBilling({ [`GET ${BASE}/usage`]: { body: { data: [{ feature: "properties", used: 14, limit: null, unit: "count" }, { feature: "rent", used: 3, limit: 9, unit: "count" }] } } });
    const carte = await screen.findByRole("region", { name: "Utilisation" });
    expect((await within(carte).findByText("Biens")).closest("li")?.textContent).toBe("Biens14 / illimité");
    expect(within(carte).queryByRole("img")).toBeNull();
    expect(within(carte).getAllByRole("listitem")).toHaveLength(1);
  });

  it("signale une utilisation indisponible sans bloquer la page", async () => {
    renderBilling({ [`GET ${BASE}/usage`]: problem(500, "server_error", "Erreur serveur.") });
    expect(await screen.findByText("L’utilisation de la formule n’a pas pu être chargée.")).toBeTruthy();
    expect(await screen.findByRole("region", { name: "Formule actuelle" })).toBeTruthy();
  });

  it("n’annonce pas une formule comme couvrante quand seul le nombre de collaborateurs la dépasse", async () => {
    const view = renderBilling({
      [`GET ${BASE}/usage`]: {
        body: { data: [{ feature: "properties", used: 1, limit: 1, unit: "count" }, { feature: "users", used: 4, limit: 1, unit: "count" }] },
      },
    });
    await view.user.click(await screen.findByRole("button", { name: "Changer de formule" }));
    const choix = await screen.findByRole("dialog", { name: "Changer de formule" });
    expect(await within(choix).findByText("Vous gérez 1 bien et 4 collaborateurs : la formule Gratuit en couvre 1 et 1. Silver les couvre tous.")).toBeTruthy();
  });

  it("explique dans la fenêtre de choix ce que couvre la formule actuelle", async () => {
    const view = renderBilling({
      [`GET ${BASE}/usage`]: {
        body: { data: [{ feature: "properties", used: 14, limit: 1, unit: "count" }, { feature: "users", used: 4, limit: 1, unit: "count" }] },
      },
    });
    await view.user.click(await screen.findByRole("button", { name: "Changer de formule" }));
    const choix = await screen.findByRole("dialog", { name: "Changer de formule" });
    expect(await within(choix).findByText("Vous gérez 14 biens et 4 collaborateurs : la formule Gratuit en couvre 1 et 1. Gold les couvre tous.")).toBeTruthy();
    expect(within(choix).getByText("Formule actuelle : Gratuit · Agence Soleil")).toBeTruthy();
  });

  it("programme le retour au plan Gratuit puis reprend le renouvellement", async () => {
    const view = renderBilling({
      [`GET ${BASE}`]: { body: subscriptionActive },
      [`POST ${BASE}/cancel`]: { body: subscriptionCancelling },
      [`POST ${BASE}/resume`]: { body: subscriptionActive },
    });

    await view.user.click(await screen.findByRole("button", { name: "Passer au plan Gratuit" }));
    const fenetre = await screen.findByRole("dialog", { name: "Passer au plan Gratuit ?" });
    expect(within(fenetre).getByText(/reste active jusqu’au 12\/01\/2027/)).toBeTruthy();
    await view.user.click(within(fenetre).getByRole("button", { name: "Arrêter le renouvellement" }));

    const actuelle = screen.getByRole("region", { name: "Formule actuelle" });
    expect(await within(actuelle).findByText("Résiliation programmée")).toBeTruthy();
    await view.user.click(within(actuelle).getByRole("button", { name: "Reprendre le renouvellement" }));
    expect(await within(actuelle).findByText("Active")).toBeTruthy();
    expect(view.callsTo("POST", `${BASE}/resume`)).toHaveLength(1);
  });

  it("liste les factures Stripe et ouvre le portail du moyen de paiement", async () => {
    const view = renderBilling({
      [`GET ${BASE}`]: { body: subscriptionActive },
      [`GET ${BASE}/invoices`]: { body: invoices },
      [`POST ${BASE}/portal`]: { body: portal },
    });

    const factures = await screen.findByRole("region", { name: "Factures" });
    const pdf = await within(factures).findByRole("link", { name: "PDF de la facture D3AB57CB-0006" });
    expect(pdf.getAttribute("href")).toMatch(/^https:\/\/pay\.stripe\.com\/invoice\//);
    expect(pdf.getAttribute("rel")).toBe("noopener noreferrer");
    expect(within(factures).getByText(/· 441(,00)?\s€ TTC$/)).toBeTruthy();

    await view.user.click(screen.getByRole("button", { name: "Gérer les moyens de paiement" }));
    await waitFor(() => {
      expect(view.navigate).toHaveBeenCalledWith("https://billing.stripe.com/p/session/test_fixture");
    });
    await expectNoA11yViolations(view.container);
  });

  it("rappelle l’agence abonnée dans la carte Facturation sans inventer l’adresse ni la TVA", async () => {
    renderBilling({ [`GET ${BASE}`]: { body: subscriptionActive }, [`GET ${BASE}/invoices`]: { body: invoices } });

    const carte = await screen.findByRole("region", { name: "Facturation" });
    expect(within(carte).getByText("Société")).toBeTruthy();
    expect(within(carte).getByText("Agence Soleil")).toBeTruthy();
    expect(within(carte).getByText(/saisis et modifiés chez Stripe/)).toBeTruthy();
    expect(within(carte).queryByText(/Non renseigné/)).toBeNull();
    expect(within(carte).queryByText("N° de TVA")).toBeNull();
  });

  it("refuse un lien de facture qui n’est pas en https", async () => {
    const piege = { data: [{ ...invoices.data[0], pdf_url: "javascript:alert(1)" }] };
    renderBilling({ [`GET ${BASE}`]: { body: subscriptionActive }, [`GET ${BASE}/invoices`]: { body: piege } });

    const factures = await screen.findByRole("region", { name: "Factures" });
    expect(await within(factures).findByText("Factures indisponibles")).toBeTruthy();
    expect(within(factures).queryByRole("link")).toBeNull();
  });

  it("montre les formules sans action ni facture à un gestionnaire", async () => {
    const view = renderBilling({}, "manager");

    expect(await screen.findByText("Seuls le titulaire et les administrateurs de l’agence changent de formule.")).toBeTruthy();
    expect(within(await planCard("Silver")).getByRole("button", { name: "Passer à Silver" }).hasAttribute("disabled")).toBe(true);
    expect(screen.queryByRole("region", { name: "Factures" })).toBeNull();
    expect(screen.queryByRole("region", { name: "Facturation" })).toBeNull();
    expect(view.callsTo("GET", `${BASE}/invoices`)).toHaveLength(0);
  });

  it("bloque la souscription quand le paiement en ligne n’est pas ouvert", async () => {
    renderBilling({ [`GET ${BASE}/plans`]: { body: { ...plans, meta: { ...plans.meta, online_payment: false } } } });

    expect(await screen.findByText(/n’est pas encore ouvert dans la devise de votre agence/)).toBeTruthy();
    expect(within(await planCard("Gold")).getByRole("button", { name: "Passer à Gold" }).hasAttribute("disabled")).toBe(true);
  });
  it("détaille chaque formule du catalogue avec ses quotas et le prix de l’autre périodicité", async () => {
    const view = renderBilling();
    const gratuit = await planCard("Gratuit");
    const textes = (carte: HTMLElement) => within(carte).getAllByRole("listitem").map((ligne) => ligne.textContent);
    expect(textes(gratuit)).toEqual(["1 bien", "2 locataires, 2 baux", "4 états des lieux", "50 Mo d’espace", "1 utilisateur", "Sans signature"]);
    expect(within(gratuit).getByText("sans engagement")).toBeTruthy();
    expect(textes(await planCard("Silver"))).toEqual(["5 biens", "Baux illimités", "500 Mo d’espace", "Équipe illimitée", "10 signatures par mois"]);
    expect(textes(await planCard("Gold"))).toEqual(["Biens illimités", "Baux illimités", "5 Go d’espace", "Équipe illimitée", "20 signatures par mois"]);
    expect(within(await planCard("Silver")).getByText(/ou 58(,00)?\s€ HT par an/)).toBeTruthy();
    await view.user.click(screen.getByRole("radio", { name: "Annuel, 1 mois offerts" }));
    expect(within(await planCard("Silver")).getByText(/ou 4,90\s€ HT par mois/)).toBeTruthy();
    expect(screen.getByText("Votre formule, son paiement par Stripe et vos factures eGuardImmo.")).toBeTruthy();
  });

  it("propose « Passer à Gratuit » sur la carte Gratuit d’un abonné et programme le retour", async () => {
    const view = renderBilling({
      [`GET ${BASE}`]: { body: subscriptionActive },
      [`POST ${BASE}/cancel`]: { body: subscriptionCancelling },
    });

    const gratuit = await planCard("Gratuit");
    expect(within(await planCard("Silver")).getByRole("button", { name: "Formule actuelle" }).hasAttribute("disabled")).toBe(true);
    await view.user.click(within(gratuit).getByRole("button", { name: "Passer à Gratuit" }));
    const fenetre = await screen.findByRole("dialog", { name: "Passer au plan Gratuit ?" });
    await view.user.click(within(fenetre).getByRole("button", { name: "Arrêter le renouvellement" }));

    expect(await within(await planCard("Gratuit")).findByRole("button", { name: "Retour à Gratuit programmé" })).toBeTruthy();
    expect(view.callsTo("POST", `${BASE}/cancel`)).toHaveLength(1);
  });

  it("ne propose pas « Passer à Gratuit » à un gestionnaire ni à une agence déjà gratuite", async () => {
    renderBilling({ [`GET ${BASE}`]: { body: subscriptionActive } }, "manager");
    expect(within(await planCard("Gratuit")).getByRole("button", { name: "Passer à Gratuit" }).hasAttribute("disabled")).toBe(true);
    expect(within(await planCard("Silver")).queryByRole("button", { name: /Passer à/ })).toBeNull();
  });

  it("rappelle le tarif de la formule payée dans la formule actuelle", async () => {
    renderBilling({ [`GET ${BASE}`]: { body: subscriptionActive } });
    const actuelle = await screen.findByRole("region", { name: "Formule actuelle" });
    expect(within(actuelle).getByText("Formule Silver, mensuelle")).toBeTruthy();
    expect(within(actuelle).getByText("Période en cours depuis le 12/12/2026 · renouvellement le 12/01/2027")).toBeTruthy();
    expect(within(actuelle).getByText(/4,90\s€ HT par mois/)).toBeTruthy();
    expect(within(actuelle).getByText(/La formule est aussi visible et modifiable depuis le badge « Silver » de la barre du haut\./)).toBeTruthy();
  });

  it("compare les formules dans la fenêtre de choix avec les libellés détaillés", async () => {
    const view = renderBilling();
    await view.user.click(await screen.findByRole("button", { name: "Changer de formule" }));
    const choix = await screen.findByRole("dialog", { name: "Changer de formule" });
    const lignes = (nom: string) => within(within(choix).getByRole("radio", { name: nom })).getAllByRole("listitem").map((ligne) => ligne.textContent);
    expect(lignes("Formule Gratuit")).toEqual(["1 bien", "2 locataires et 2 baux", "4 états des lieux", "50 Mo de documents", "1 utilisateur", "Sans signature"]);
    expect(lignes("Formule Silver")).toEqual(["5 biens", "Locataires, baux et états des lieux illimités", "500 Mo de documents", "Utilisateurs illimités", "10 signatures électroniques par mois"]);
    expect(lignes("Formule Gold")).toContain("5 Go de documents");
    expect(within(choix).getByRole("radio", { name: "Formule Gratuit" }).textContent).toContain("Sans engagement");
    expect(within(choix).getByRole("radio", { name: "Formule Silver" }).textContent).toContain("Choisir Silver");
  });

  it("récapitule la formule à payer sans calculer de TVA côté client", async () => {
    const view = renderBilling({ [`POST ${BASE}/checkout`]: { body: checkout } });

    await view.user.click(await screen.findByRole("radio", { name: "Annuel, 1 mois offerts" }));
    await view.user.click(within(await planCard("Silver")).getByRole("button", { name: "Passer à Silver" }));

    const fenetre = await screen.findByRole("dialog", { name: "Payer la formule Silver" });
    expect(within(fenetre).getByText("Activée dès la confirmation du paiement")).toBeTruthy();
    const recap = within(fenetre).getByRole("complementary", { name: "Récapitulatif" });
    expect(within(recap).getByText("Formule Silver, annuelle")).toBeTruthy();
    expect(within(recap).getByText(/^58(,00)?\s€ HT$/)).toBeTruthy();
    expect(within(recap).getByText("Agence Soleil")).toBeTruthy();
    expect(within(recap).queryByText(/TVA 20/)).toBeNull();
    expect(within(fenetre).getByText(/eGuardImmo ne voit ni ne conserve vos données de carte/)).toBeTruthy();
  });

  it("ouvre le portail Stripe depuis « Modifier la facturation »", async () => {
    const view = renderBilling({ [`GET ${BASE}`]: { body: subscriptionActive }, [`POST ${BASE}/portal`]: { body: portal } });

    const carte = await screen.findByRole("region", { name: "Facturation" });
    await view.user.click(within(carte).getByRole("button", { name: "Modifier la facturation" }));
    await waitFor(() => {
      expect(view.navigate).toHaveBeenCalledWith("https://billing.stripe.com/p/session/test_fixture");
    });
  });

  it("indique l’état de chaque facture", async () => {
    renderBilling({ [`GET ${BASE}`]: { body: subscriptionActive }, [`GET ${BASE}/invoices`]: { body: { data: [{ ...invoices.data[0], status: "open" }, invoices.data[1]] } } });
    const factures = await screen.findByRole("region", { name: "Factures" });
    expect(await within(factures).findByText("À payer")).toBeTruthy();
    expect(within(factures).getByText("Payée")).toBeTruthy();
  });

  it("affiche les signatures électroniques quand l’API en fournit l’utilisation", async () => {
    renderBilling({ [`GET ${BASE}/usage`]: { body: { data: [{ feature: "signatures_monthly", used: 6, limit: 20, unit: "count" }, { feature: "storage_mb", used: 800, limit: 5120, unit: "megabytes" }] } } });
    const carte = await screen.findByRole("region", { name: "Utilisation" });
    expect((await within(carte).findByText("Signatures électroniques")).closest("li")?.textContent).toBe("Signatures électroniques6 / 20");
    expect((await within(carte).findByText("Documents")).closest("li")?.textContent).toBe("Documents800 Mo / 5 Go");
  });
});
