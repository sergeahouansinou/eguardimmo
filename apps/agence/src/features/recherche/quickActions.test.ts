import { describe, expect, it } from "vitest";
import { agencyQuickActions } from "./quickActions";

describe("actions rapides de l’agence", () => {
  it("mène aux écrans d’encaissement, de relance, de relevé et de balance âgée", () => {
    const actions = agencyQuickActions({ accounting: true });

    expect(actions.map((action) => [action.id, action.href])).toEqual([
      ["paiement", "/finances/encaissements/nouveau"],
      ["relance", "/finances/impayes"],
      ["releve", "/finances/comptabilite/releve"],
      ["balance", "/finances/impayes/balance-agee"],
    ]);
  });

  it("n’offre pas le relevé de compte sans accès à la comptabilité", () => {
    const actions = agencyQuickActions({ accounting: false });

    expect(actions.map((action) => action.id)).toEqual(["paiement", "relance", "balance"]);
  });
});
