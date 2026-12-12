import { describe, expect, it } from "vitest";
import { createDemoAnnonces } from "./demo";
import type { Listing } from "./schemas";
import { NO_LISTING_FILTERS, draftsToComplete, filterListings, listingsCsv, majorAmount, placeOptions, statusCounts, toKind, toRentBand } from "./view";

async function allListings(): Promise<Listing[]> {
  const source = createDemoAnnonces();
  const items: Listing[] = [];
  let cursor: string | null = null;
  do {
    const page = await source.list(null, cursor);
    items.push(...page.items);
    cursor = page.nextCursor;
  } while (cursor !== null);
  return items;
}

const titles = (listings: readonly Listing[]) => listings.map((listing) => listing.title).sort();

describe("filtres des annonces", async () => {
  const listings = await allListings();

  it("charge les cinq annonces de démonstration", () => {
    expect(listings).toHaveLength(5);
  });

  it("recherche par titre, ville, quartier et référence sans tenir compte des accents", () => {
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, search: "bordeaux" }))).toEqual(["Maison avec jardin à Bordeaux"]);
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, search: "part-dieu" }))).toEqual(["T3 familial avec balcon"]);
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, search: "H9T2X6KQ7MRE" }))).toEqual(["Studio lumineux près du canal Saint-Martin"]);
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, search: "pres du canal" }))).toEqual(["Studio lumineux près du canal Saint-Martin"]);
    expect(filterListings(listings, { ...NO_LISTING_FILTERS, search: "zzzz" })).toEqual([]);
  });

  it("filtre par type de location et par ville ou quartier", () => {
    expect(filterListings(listings, { ...NO_LISTING_FILTERS, kind: "long_term" })).toHaveLength(2);
    expect(filterListings(listings, { ...NO_LISTING_FILTERS, kind: "short_stay" })).toHaveLength(3);
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, place: "Paris" }))).toEqual(["Studio lumineux près du canal Saint-Martin", "Studio rue Mazagran"]);
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, place: "Chartrons" }))).toEqual(["Maison avec jardin à Bordeaux"]);
  });

  it("filtre par tranche de loyer en unités majeures et écarte les annonces sans prix", () => {
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, rent: "low" }))).toEqual(["Maison avec jardin à Bordeaux", "Studio lumineux près du canal Saint-Martin", "Studio rue Mazagran"]);
    expect(titles(filterListings(listings, { ...NO_LISTING_FILTERS, rent: "mid" }))).toEqual(["T3 familial avec balcon"]);
    expect(filterListings(listings, { ...NO_LISTING_FILTERS, rent: "high" })).toEqual([]);
  });

  it("range 500 et 1 000 dans la tranche intermédiaire", () => {
    const base = listings[0];
    if (!base) throw new Error("Aucune annonce de démonstration");
    const at = (amount: number): Listing => ({ ...base, price: { amount, currency: "EUR" } });
    const kept = (amount: number, rent: "low" | "mid" | "high") => filterListings([at(amount)], { ...NO_LISTING_FILTERS, rent }).length;
    expect([kept(49900, "low"), kept(50000, "mid"), kept(100000, "mid"), kept(100100, "high")]).toEqual([1, 1, 1, 1]);
    expect([kept(50000, "low"), kept(100000, "high"), kept(49900, "mid")]).toEqual([0, 0, 0]);
  });

  it("convertit les montants selon les décimales de la devise", () => {
    expect(majorAmount({ amount: 98000, currency: "EUR" })).toBe(980);
    expect(majorAmount({ amount: 98000, currency: "XOF" })).toBe(98000);
  });

  it("compte les statuts et liste les lieux sans doublon", () => {
    expect(statusCounts(listings)).toEqual({ all: 5, draft: 2, published: 2, archived: 1 });
    expect(placeOptions(listings)).toEqual(["Bordeaux", "Canal Saint-Martin", "Chartrons", "Gare", "Lyon", "Paris", "Part-Dieu", "Strasbourg Saint-Denis"]);
  });

  it("résume les brouillons à compléter avec les éléments manquants", () => {
    expect(draftsToComplete(listings)).toEqual({ count: 2, missing: "le prix, la ville, la capacité d’accueil" });
    expect(draftsToComplete(listings.filter((listing) => listing.status === "published"))).toEqual({ count: 0, missing: "" });
    const complete = listings.filter((listing) => listing.status === "draft").map((listing) => ({ ...listing, missing: [] }));
    expect(draftsToComplete(complete)).toEqual({ count: 0, missing: "" });
  });

  it("ignore une valeur de filtre inconnue", () => {
    expect(toKind("long_term")).toBe("long_term");
    expect(toKind("autre")).toBe("all");
    expect(toRentBand("mid")).toBe("mid");
    expect(toRentBand("autre")).toBe("all");
  });

  it("exporte les annonces en CSV avec prix en unités majeures", () => {
    const csv = listingsCsv(filterListings(listings, { ...NO_LISTING_FILTERS, search: "T3 familial" }));
    const [header, row] = csv.split(/\r?\n/);
    expect(header).toBe("Référence;Titre;Statut;Type de location;Type de bien;Ville;Quartier;Prix;Devise;Unité du prix;Publiée le");
    expect(row).toBe("w6c4n8jb5ysg;T3 familial avec balcon;Publiée;Longue durée;Appartement;Lyon;Part-Dieu;980.00;EUR;par mois;2026-10-20");
  });
});
