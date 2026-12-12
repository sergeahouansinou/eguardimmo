import type { Metadata } from "next";
import { ApiOnly } from "@/features/gestion/ApiOnly";
import { BalanceAgeeScreen } from "@/features/gestion/screens";

export const metadata: Metadata = { title: "Balance âgée" };

export default function Page() {
  return <ApiOnly><BalanceAgeeScreen /></ApiOnly>;
}
