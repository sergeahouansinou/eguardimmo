import { helpCenterSchema } from "@eguardimmo/messagerie";
import { describe, expect, it } from "vitest";
import { AGENCE_HELP_UPDATED_AT, agenceHelpCenter } from "./aide";
import { unavailableFamilyOf } from "./capabilities";
import { agenceRoutes } from "./routes";

const articles = agenceHelpCenter.categories.flatMap((category) => category.articles);

describe("aide de l'agence en mode api", () => {
  it("respecte le contrat de la messagerie et porte une date de mise à jour", () => {
    expect(helpCenterSchema.safeParse(agenceHelpCenter).success).toBe(true);
    expect(AGENCE_HELP_UPDATED_AT).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    expect(Number.isNaN(Date.parse(AGENCE_HELP_UPDATED_AT))).toBe(false);
  });

  it("n'a ni identifiant en double ni catégorie vide", () => {
    expect(new Set(articles.map((article) => article.id)).size).toBe(articles.length);
    expect(new Set(agenceHelpCenter.categories.map((category) => category.id)).size).toBe(agenceHelpCenter.categories.length);
    for (const category of agenceHelpCenter.categories) expect(category.articles.length, category.id).toBeGreaterThan(0);
  });

  it("ne renvoie que vers des écrans réels, avec un libellé", () => {
    const linked = articles.filter((article) => article.href !== undefined);
    expect(linked.length).toBeGreaterThan(0);
    for (const article of linked) {
      expect(unavailableFamilyOf(article.href ?? ""), article.id).toBeNull();
      expect(article.hrefLabel, article.id).toBeTruthy();
    }
  });

  it("n'affiche aucune donnée de démonstration ni contact inventé", () => {
    const text = JSON.stringify(agenceHelpCenter);
    for (const forbidden of ["example", "+33", "00 00", "Delmas", "Chevalier"]) expect(text).not.toContain(forbidden);
    expect(agenceHelpCenter.contact).toEqual([]);
    expect(agenceHelpCenter.emergency).toEqual([]);
  });

  it("présente la catégorie Mandats et mandants avec ses trois questions", () => {
    const category = agenceHelpCenter.categories.find((candidate) => candidate.id === "mandats");
    expect(category?.title).toBe("Mandats et mandants");
    expect(category?.articles.map((article) => article.id)).toEqual(["mandat-creer", "mandat-renouveler", "devis-refuse"]);
  });

  it("répond aux six questions de la planche, avec un lien vers un écran existant", () => {
    const expected: Record<string, string> = {
      "mandat-creer": agenceRoutes.mandatNew,
      "mandat-renouveler": agenceRoutes.mandats,
      "devis-refuse": agenceRoutes.devis,
      "honoraires-calcul": agenceRoutes.honorairesBareme,
      "conformite-pieces": agenceRoutes.conformite,
      "reversements-delai": agenceRoutes.reversements,
    };
    for (const [id, href] of Object.entries(expected)) {
      const article = articles.find((candidate) => candidate.id === id);
      expect(article, id).toBeDefined();
      expect(article?.question.endsWith("?"), id).toBe(true);
      expect(article?.answer.trim().length, id).toBeGreaterThan(40);
      expect(article?.href, id).toBe(href);
      expect(article?.hrefLabel, id).toBeTruthy();
    }
  });

  it("range les nouvelles questions dans les catégories de la planche", () => {
    const categoryOf = (id: string) => agenceHelpCenter.categories.find((category) => category.articles.some((article) => article.id === id))?.id;
    expect(categoryOf("honoraires-calcul")).toBe("reversements");
    expect(categoryOf("reversements-delai")).toBe("reversements");
    expect(categoryOf("conformite-pieces")).toBe("equipe");
  });

  it("suit l'ordre de la planche et ne propose en ressource que des écrans réels", () => {
    expect(agenceHelpCenter.categories.slice(0, 3).map((category) => category.title)).toEqual(["Mandats et mandants", "Reversements et honoraires", "Équipe et sécurité"]);
    const reversements = agenceHelpCenter.categories[1]?.articles.map((article) => article.id);
    expect(reversements?.slice(0, 3)).toEqual(["honoraires-calcul", "reversements-delai", "impayes-relance"]);
    expect(agenceHelpCenter.resources?.map((resource) => resource.href)).toEqual([agenceRoutes.conformite]);
  });

  it("n'annonce ni signature électronique ni délai chiffré inventé", () => {
    const text = JSON.stringify(agenceHelpCenter).toLowerCase();
    expect(text).not.toContain("signature électronique");
    expect(text).not.toContain("demander un rappel");
  });
});
