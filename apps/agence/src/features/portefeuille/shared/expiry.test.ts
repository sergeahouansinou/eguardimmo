import { describe, expect, it } from "vitest";
import { expiryOptions, matchesExpiry } from "./expiry";

describe("filtre d'échéance", () => {
  it("propose l'année courante, la suivante et la suivante ou après", () => {
    expect(expiryOptions("2026-11-13")).toEqual([
      { value: "toutes", label: "Toutes" },
      { value: "2026", label: "En 2026" },
      { value: "2027", label: "En 2027" },
      { value: "2028", label: "En 2028 ou après" },
    ]);
    expect(expiryOptions("2027-02-01").at(-1)?.label).toBe("En 2029 ou après");
  });

  it("retient l'année exacte, et toutes les années à partir de la dernière option", () => {
    expect(matchesExpiry("toutes", "2026-11-13", "2019-01-01")).toBe(true);
    expect(matchesExpiry("2027", "2026-11-13", "2027-12-31")).toBe(true);
    expect(matchesExpiry("2027", "2026-11-13", "2028-01-01")).toBe(false);
    expect(matchesExpiry("2028", "2026-11-13", "2031-06-30")).toBe(true);
    expect(matchesExpiry("2028", "2026-11-13", "2027-12-31")).toBe(false);
  });
});
