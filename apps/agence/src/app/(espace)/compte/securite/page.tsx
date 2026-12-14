import type { Metadata } from "next";
import { SecurityApiPage } from "@/features/compte/api/SecurityApiPage";
import { SecurityPage } from "@/features/compte/SecurityPage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Sécurité" };

export default function Page() {
  return dataSource === "api" ? <SecurityApiPage /> : <SecurityPage />;
}
