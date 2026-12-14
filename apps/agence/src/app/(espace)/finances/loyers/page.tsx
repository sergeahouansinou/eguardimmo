import type { Metadata } from "next";
import { ApiOnly } from "@/features/gestion/ApiOnly";
import { LoyersConnectedScreen } from "@/features/finances/connecte/screens";

export const metadata: Metadata = { title: "Loyers" };

export default function Page() {
  return <ApiOnly><LoyersConnectedScreen /></ApiOnly>;
}
