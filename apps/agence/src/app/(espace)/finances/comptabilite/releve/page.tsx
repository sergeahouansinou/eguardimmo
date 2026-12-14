import type { Metadata } from "next";
import { StatementApiPage } from "@/features/comptabilite/StatementApiPage";
import { StatementPage } from "@/features/comptabilite/StatementPage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Relevé de bail" };

export default function Page() {
  return dataSource === "api" ? <StatementApiPage /> : <StatementPage />;
}
