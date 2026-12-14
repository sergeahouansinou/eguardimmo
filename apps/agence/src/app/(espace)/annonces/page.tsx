import type { Metadata } from "next";
import { AnnoncesApiPage } from "@/features/annonces/AnnoncesApiPage";
import { AnnoncesPage } from "@/features/annonces/AnnoncesPage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Annonces" };

export default function Page() {
  return dataSource === "api" ? <AnnoncesApiPage /> : <AnnoncesPage />;
}
