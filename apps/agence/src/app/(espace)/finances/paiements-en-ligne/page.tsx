import type { Metadata } from "next";
import { ApiOnly } from "@/features/gestion/ApiOnly";
import { PaiementsEnLigneConnectedScreen } from "@/features/finances/connecte/screens";

export const metadata: Metadata = { title: "Paiements en ligne" };

export default function Page() {
  return <ApiOnly><PaiementsEnLigneConnectedScreen /></ApiOnly>;
}
