import type { Metadata } from "next";
import { AccountsApiPage } from "@/features/comptabilite/AccountsApiPage";
import { AccountsPage } from "@/features/comptabilite/AccountsPage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Comptabilité" };

export default function Page() {
  return dataSource === "api" ? <AccountsApiPage /> : <AccountsPage />;
}
