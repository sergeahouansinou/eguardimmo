import { describe, expect, it } from "vitest";
import { createDemoSource, parsePortefeuille } from "../source";
import { endsWithinSixMonths, hasDebt, needsRevision, nextRevisionIso } from "./bailRules";

const TODAY = "2026-11-13";

async function demoBail(number: string) {
  const data = parsePortefeuille(await createDemoSource().load());
  const bail = data.baux.find((item) => item.number === number);
  if (!bail) throw new Error(`Bail ${number} absent de la démo`);
  return bail;
}

describe("règles des baux de démonstration", () => {
  it("place la prochaine révision au prochain anniversaire du bail", () => {
    expect(nextRevisionIso({ startIso: "2024-12-01" }, TODAY)).toBe("2026-12-01");
    expect(nextRevisionIso({ startIso: "2024-11-13" }, TODAY)).toBe("2027-11-13");
    expect(nextRevisionIso({ startIso: "2026-11-20" }, TODAY)).toBe("2027-11-20");
  });

  it("signale une révision seulement dans les 60 jours et sur un bail en cours", async () => {
    const soon = await demoBail("B-2024-031");
    expect(needsRevision(soon, TODAY)).toBe(true);
    expect(needsRevision(soon, "2026-09-30")).toBe(false);
    expect(needsRevision(soon, "2026-10-02")).toBe(true);
    expect(needsRevision({ ...soon, status: "termine" }, TODAY)).toBe(false);
  });

  it("borne les fins de bail à six mois et exclut les baux échus", async () => {
    const bail = await demoBail("B-2024-003");
    expect(endsWithinSixMonths(bail, TODAY)).toBe(true);
    expect(endsWithinSixMonths(bail, "2026-07-30")).toBe(false);
    expect(endsWithinSixMonths(bail, "2026-07-31")).toBe(true);
    expect(endsWithinSixMonths(bail, "2027-02-01")).toBe(false);
  });

  it("ne compte une dette que sur un bail en cours au solde négatif", async () => {
    const overdue = await demoBail("B-2026-007");
    expect(hasDebt(overdue)).toBe(true);
    expect(hasDebt({ ...overdue, status: "termine" })).toBe(false);
    expect(hasDebt(await demoBail("B-2025-009"))).toBe(false);
  });
});
