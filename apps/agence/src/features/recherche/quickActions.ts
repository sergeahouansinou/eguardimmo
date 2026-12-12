import type { DataSearch } from "@eguardimmo/shell";
import { agenceRoutes } from "@/espace/routes";

export type QuickActions = NonNullable<DataSearch["quickActions"]>;

export function agencyQuickActions(options: { accounting: boolean }): QuickActions {
  return [
    { id: "paiement", label: "Enregistrer un paiement", detail: "Ouvre la saisie d’un encaissement", href: agenceRoutes.encaissementNew, keywords: ["encaissement", "loyer", "règlement"] },
    { id: "relance", label: "Envoyer une relance", detail: "Choisir le dossier dans les impayés et dettes", href: agenceRoutes.impayes, keywords: ["relancer", "impayé", "dette", "recouvrement"] },
    ...(options.accounting
      ? [{ id: "releve", label: "Exporter un relevé de compte", detail: "Par bail et par période, en PDF ou en Excel", href: agenceRoutes.comptabiliteReleve, keywords: ["relevé", "compte", "locataire", "export"] }]
      : []),
    { id: "balance", label: "Voir la balance âgée", detail: "Dettes par ancienneté, lot et mandant", href: agenceRoutes.balanceAgee, keywords: ["dettes", "ancienneté", "impayés"] },
  ];
}
