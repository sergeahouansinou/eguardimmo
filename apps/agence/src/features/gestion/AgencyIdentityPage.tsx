"use client";

import { IdentiteLegalePage } from "@eguardimmo/gestion";
import type { LegalFrameProps } from "@eguardimmo/gestion";
import { agenceRoutes } from "@/espace/routes";
import { SettingsPage } from "@/features/kit/SettingsPage";

function Frame(props: LegalFrameProps) {
  return <SettingsPage currentHref={agenceRoutes.reglages} {...props} />;
}

export function AgencyIdentityPage() {
  return <IdentiteLegalePage Frame={Frame} />;
}
