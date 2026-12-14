import type { Metadata } from "next";
import { EntriesApiPage } from "@/features/comptabilite/EntriesApiPage";
import { EntriesPage } from "@/features/comptabilite/EntriesPage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Écritures comptables" };

export default function Page() {
  return dataSource === "api" ? <EntriesApiPage /> : <EntriesPage />;
}
