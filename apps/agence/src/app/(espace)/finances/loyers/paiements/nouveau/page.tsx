import type { Metadata } from "next";
import { ApiOnly } from "@/features/gestion/ApiOnly";
import { SaisiePaiementConnectedScreen } from "@/features/finances/connecte/screens";

export const metadata: Metadata = { title: "Enregistrer un paiement de loyer" };

export default function Page() {
  return <ApiOnly><SaisiePaiementConnectedScreen /></ApiOnly>;
}
