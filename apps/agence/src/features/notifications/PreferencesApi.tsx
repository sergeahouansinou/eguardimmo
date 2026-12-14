"use client";

import { NotificationPreferencesPanel, useShellData } from "@eguardimmo/shell";
import type { PreferencesFrame } from "@eguardimmo/shell";
import Link from "next/link";
import { SettingsPage } from "@/features/kit/SettingsPage";
import { agenceRoutes } from "@/espace/routes";
import { arrangePreferences } from "./preferenceArrangement";

const SUBTITLE = "Choisissez les événements qui vous alertent, et par quel canal.";

function ChannelsCard() {
  const email = useShellData().data?.user.email;
  const channels = [
    { label: "E-mail", detail: email ?? "Adresse vérifiée de votre compte" },
    { label: "Application", detail: "Cloche de l’en-tête" },
    { label: "Mobile", detail: "Notification sur le téléphone, à régler depuis l’application mobile" },
  ];
  return (
    <aside aria-labelledby="canaux" className="flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface p-4">
      <h2 id="canaux" className="text-block-title text-fg">Canaux</h2>
      <ul>
        {channels.map((channel) => (
          <li key={channel.label} className="flex min-w-0 flex-col border-t border-line py-2 first:border-t-0">
            <span className="text-body-strong text-fg">{channel.label}</span>
            <span className="text-caption break-words text-fg-subtle">{channel.detail}</span>
          </li>
        ))}
      </ul>
      <Link href={agenceRoutes.notifications} className="text-caption text-action hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus">
        Voir toutes les notifications
      </Link>
    </aside>
  );
}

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
    <div className="grid min-w-0 items-start gap-3 xl:grid-cols-[minmax(0,1fr)_18.75rem]">
      <div className="flex min-w-0 flex-col gap-3">{content}</div>
      <ChannelsCard />
    </div>
  </SettingsPage>
);

export function PreferencesApi() {
  return <NotificationPreferencesPanel audience="staff" frame={frame} arrange={arrangePreferences} />;
}
