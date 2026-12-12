import { describe, expect, it } from "vitest";
import { createDemoData } from "../demo";
import { indexPortefeuille } from "../selectors";
import { NO_FILTERS, buildLines, debtMinor, filterLines, filterOptions, lettingLabel, segmentCounts, toSegment } from "./biensLines";

const index = indexPortefeuille(createDemoData());
const TODAY = index.data.todayIso;
const lines = buildLines(index);
const names = (filtered: ReturnType<typeof filterLines>) => filtered.map((line) => line.bien.name).sort();

describe("lignes des biens sous mandat", () => {
  it("reprennent les 14 lots sous mandat opérationnel", () => {
    expect(lines).toHaveLength(14);
  });

  it("comptent les segments de la planche", () => {
    expect(segmentCounts(lines, TODAY)).toEqual({ tous: 14, dette: 3, preavis: 1, vacants: 0, renouveler: 4 });
  });

  it("isole les lots en dette et totalise leur dette", () => {
    const filtered = filterLines(lines, { ...NO_FILTERS, segment: "dette" }, TODAY);
    expect(names(filtered)).toEqual(["Apt 7", "Lot 3", "Studio 4"]);
    expect(filtered.reduce((sum, line) => sum + debtMinor(line), 0)).toBe(126000);
  });

  it("isole les lots dont le mandat est à renouveler", () => {
    expect(names(filterLines(lines, { ...NO_FILTERS, segment: "renouveler" }, TODAY))).toEqual(["Apt 2", "Apt 5", "Apt 6", "Maison Les Pins"]);
  });

  it("isole les lots en préavis", () => {
    expect(names(filterLines(lines, { ...NO_FILTERS, segment: "preavis" }, TODAY))).toEqual(["Apt 6"]);
  });

  it("filtre par type de location, dette, type de bien, ville et locataire", () => {
    expect(names(filterLines(lines, { ...NO_FILTERS, letting: "meuble" }, TODAY))).toEqual(["Apt 5", "Apt 7", "Lot 3", "Studio 4"]);
    expect(filterLines(lines, { ...NO_FILTERS, letting: "vide" }, TODAY)).toHaveLength(10);
    expect(names(filterLines(lines, { ...NO_FILTERS, debt: "avec" }, TODAY))).toEqual(["Apt 7", "Lot 3", "Studio 4"]);
    expect(filterLines(lines, { ...NO_FILTERS, debt: "sans" }, TODAY)).toHaveLength(11);
    expect(names(filterLines(lines, { ...NO_FILTERS, kind: "Studio" }, TODAY))).toEqual(["Studio 4"]);
    expect(filterLines(lines, { ...NO_FILTERS, city: "Villeurbanne" }, TODAY)).toHaveLength(4);
    const tenant = lines.find((line) => line.bien.name === "Apt 12")?.tenant;
    expect(names(filterLines(lines, { ...NO_FILTERS, tenantId: tenant?.id ?? "absent" }, TODAY))).toEqual(["Apt 12"]);
  });

  it("recherche par nom, adresse, locataire et référence de bail ou de mandat", () => {
    const bail = lines.find((line) => line.bien.name === "Apt 12")?.bail;
    const mandat = lines.find((line) => line.bien.name === "Apt 12")?.mandat;
    expect(names(filterLines(lines, { ...NO_FILTERS, search: "gambetta" }, TODAY))).toEqual(["Apt 3", "Apt 7", "Apt 9"]);
    expect(names(filterLines(lines, { ...NO_FILTERS, search: "anais roux" }, TODAY))).toEqual(["Studio 4"]);
    expect(names(filterLines(lines, { ...NO_FILTERS, search: bail?.number ?? "absent" }, TODAY))).toEqual(["Apt 12"]);
    expect(filterLines(lines, { ...NO_FILTERS, search: mandat?.number ?? "absent" }, TODAY).map((line) => line.bien.name)).toContain("Apt 12");
  });

  it("propose des options issues des seules lignes affichées", () => {
    const options = filterOptions(lines);
    expect(options.cities).toEqual(["Écully", "Lyon", "Villeurbanne"]);
    expect(options.kinds).toContain("T1 bis");
    expect(options.mandants.map((item) => item.label)).toContain("Marc Chevalier");
    expect(options.tenants).toHaveLength(14);
  });

  it("nomme le type de location et ignore un segment inconnu", () => {
    expect(lettingLabel(undefined)).toBe("—");
    expect(lettingLabel(lines.find((line) => line.bien.name === "Studio 4")?.bail)).toBe("Meublé");
    expect(lettingLabel(lines.find((line) => line.bien.name === "Apt 12")?.bail)).toBe("Vide");
    expect(toSegment("vacants")).toBe("vacants");
    expect(toSegment("payes")).toBe("tous");
  });
});

describe("lots vacants", () => {
  it("considère vacant un lot sans bail en cours", () => {
    const data = createDemoData();
    const ended = data.baux.find((bail) => bail.status === "en_cours");
    if (!ended) throw new Error("Aucun bail en cours dans les fixtures");
    const vacant = buildLines(indexPortefeuille({ ...data, baux: data.baux.map((bail) => (bail.id === ended.id ? { ...bail, status: "termine" } : bail)) }));
    expect(segmentCounts(vacant, data.todayIso).vacants).toBe(1);
    expect(filterLines(vacant, { ...NO_FILTERS, segment: "vacants" }, data.todayIso).map((line) => line.bien.id)).toEqual([ended.bienId]);
    expect(filterLines(vacant, { ...NO_FILTERS, letting: "vide" }, data.todayIso).map((line) => line.bien.id)).not.toContain(ended.bienId);
  });
});
