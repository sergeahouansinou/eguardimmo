"use client";

import { NotificationPreferencesPanel } from "@eguardimmo/shell";
import type { PreferencesFrame } from "@eguardimmo/shell";
import Link from "next/link";
import { SettingsPage } from "@/features/kit/SettingsPage";
import { agenceRoutes } from "@/espace/routes";

const SUBTITLE = "Choisissez les événements qui vous alertent, et par quel canal.";

const frame: PreferencesFrame = (content, state) => (
  <SettingsPage
    currentHref={agenceRoutes.compteNotifications}
    subtitle={SUBTITLE}
    onSubmit={
      state
        ? (event) => {
            event.preventDefault();
            state.submit();
          }
        : undefined
    }
    onCancel={state?.cancel}
    dirty={state?.dirty}
    saving={state?.saving}
  >
    {content}
    <p className="text-caption text-fg-subtle">
      Les e-mails partent vers l’adresse vérifiée de votre compte ; les notifications sur téléphone se règlent depuis l’application mobile.{" "}
      <Link href={agenceRoutes.notifications} className="text-action hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus">
        Voir toutes les notifications
      </Link>
    </p>
  </SettingsPage>
);

export function PreferencesApi() {
  return <NotificationPreferencesPanel audience="staff" frame={frame} />;
}
