"use client";

import { SupportRequestsPage } from "@eguardimmo/messagerie";
import { SavedViews } from "@eguardimmo/shell";

export function SupportApiPage() {
  return (
    <SupportRequestsPage
      layout="table"
      title="Support"
      subtitle="Vos demandes au support d’eGuardImmo et leurs réponses."
      savedViews={(filters, apply) => <SavedViews screen="support" filters={filters} onApply={apply} />}
    />
  );
}
