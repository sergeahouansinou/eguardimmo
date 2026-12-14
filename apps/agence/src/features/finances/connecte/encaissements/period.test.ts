import { describe, expect, it } from "vitest";
import { periodError, presetPeriod, previousPeriod } from "./period";

describe("périodes des encaissements", () => {
  it("calcule les raccourcis à partir du jour", () => {
    expect(presetPeriod("today", "2026-11-13")).toEqual({ from: "2026-11-13", to: "2026-11-13" });
    expect(presetPeriod("week", "2026-03-02")).toEqual({ from: "2026-02-24", to: "2026-03-02" });
    expect(presetPeriod("month", "2028-02-10")).toEqual({ from: "2028-02-01", to: "2028-02-29" });
    expect(presetPeriod("last_month", "2026-01-31")).toEqual({ from: "2025-12-01", to: "2025-12-31" });
    expect(presetPeriod("quarter", "2026-11-13")).toEqual({ from: "2026-10-01", to: "2026-12-31" });
    expect(presetPeriod("year", "2026-11-13")).toEqual({ from: "2026-01-01", to: "2026-12-31" });
  });

  it("compare avec la période précédente de même nature", () => {
    expect(previousPeriod({ from: "2026-03-01", to: "2026-03-31" })).toEqual({ from: "2026-02-01", to: "2026-02-28" });
    expect(previousPeriod({ from: "2026-10-01", to: "2026-12-31" })).toEqual({ from: "2026-07-01", to: "2026-09-30" });
    expect(previousPeriod({ from: "2026-11-07", to: "2026-11-13" })).toEqual({ from: "2026-10-31", to: "2026-11-06" });
  });

  it("refuse ce que le serveur refuse", () => {
    expect(periodError({ from: "2025-11-01", to: "2026-11-01" })).toBeNull();
    expect(periodError({ from: "2025-11-01", to: "2026-11-02" })).toBe("La période ne peut pas dépasser un an.");
    expect(periodError({ from: "2026-11-02", to: "2026-11-01" })).toBe("La date de fin précède la date de début.");
    expect(periodError({ from: "", to: "2026-11-01" })).toBe("Indiquez les deux dates.");
  });
});
