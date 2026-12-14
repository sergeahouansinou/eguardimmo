import type { Metadata } from "next";
import { FinancesPage } from "@/features/reglages/FinancesPage";
import { AgencyDefaultsPage } from "@/features/reglages/AgencyDefaultsPage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Réglages, finances et honoraires" };

export default function Page() {
  return dataSource === "api" ? <AgencyDefaultsPage /> : <FinancesPage />;
}
