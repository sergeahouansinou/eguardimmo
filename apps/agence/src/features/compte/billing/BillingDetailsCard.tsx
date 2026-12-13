"use client";

import { Card, CardHeader, CardTitle } from "@eguardimmo/ui";
import { PortalButton } from "./PortalButton";
import type { PortalAccess } from "./PortalButton";

export function BillingDetailsCard({ organizationName, portal, guard, navigate }: PortalAccess & { organizationName: string }) {
  return (
    <Card role="region" aria-label="Facturation">
      <CardHeader>
        <CardTitle as="h2">Facturation</CardTitle>
      </CardHeader>
      <dl className="flex flex-col gap-1">
        <dt className="text-caption text-fg-subtle">Agence abonnée</dt>
        <dd className="text-body text-fg [overflow-wrap:anywhere]">{organizationName}</dd>
      </dl>
      <p className="text-caption text-fg-subtle">
        Raison sociale, adresse, numéro de TVA et e-mail des factures sont saisis et modifiés chez Stripe : eGuardImmo ne les reçoit pas et ne peut pas les afficher.
      </p>
      <PortalButton portal={portal} guard={guard} navigate={navigate}>
        Modifier la facturation
      </PortalButton>
    </Card>
  );
}
