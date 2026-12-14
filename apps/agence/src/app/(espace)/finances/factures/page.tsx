import type { Metadata } from "next";
import { ApiOnly } from "@/features/gestion/ApiOnly";
import { FacturesConnectedScreen } from "@/features/finances/connecte/screens";

export const metadata: Metadata = { title: "Factures et avoirs" };

export default function Page() {
  return <ApiOnly><FacturesConnectedScreen /></ApiOnly>;
}
