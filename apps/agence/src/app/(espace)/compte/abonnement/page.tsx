import type { Metadata } from "next";
import { BillingScreen } from "@/features/compte/billing/BillingScreen";
import { SubscriptionPage } from "@/features/compte/SubscriptionPage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Abonnement" };

export default function Page() {
  return dataSource === "api" ? <BillingScreen /> : <SubscriptionPage />;
}
