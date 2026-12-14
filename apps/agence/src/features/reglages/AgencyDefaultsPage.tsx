"use client";

import { TrustAccountCard } from "@eguardimmo/gestion";
import { bindLot } from "@/features/gestion/bind";
import { DefaultsPage } from "./DefaultsPage";

const TrustAccount = bindLot(TrustAccountCard);

export function AgencyDefaultsPage() {
  return <DefaultsPage trustAccount={<TrustAccount />} />;
}
