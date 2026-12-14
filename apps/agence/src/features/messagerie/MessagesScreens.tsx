"use client";

import { InboxPage, NewMessagePage, StaffInboxPage, StaffSectionNav, useStaffConfig } from "@eguardimmo/messagerie";
import { useSearchParams } from "next/navigation";
import { AgencyInboxPage } from "./InboxPage";
import { AgencyNewMessage } from "./NewExternalMessage";
import { AgencyThreadView } from "./ThreadView";

export function ApiMessagesHome() {
  const { capabilities } = useStaffConfig();
  const section = useSearchParams().get("section");
  if (!capabilities.readExternal) return <InboxPage />;
  if (section === "mandants" && capabilities.kinds.includes("owner")) return <StaffInboxPage kind="owner" />;
  if (section === "locataires") return <StaffInboxPage kind="tenant" />;
  return <AgencyInboxPage />;
}

export function ApiNewMessage({ recipientId, team }: { recipientId?: string; team: boolean }) {
  const { capabilities } = useStaffConfig();
  if (team || recipientId !== undefined || !capabilities.readExternal) {
    return <NewMessagePage {...(recipientId === undefined ? {} : { initialRecipientId: recipientId })} />;
  }
  return <AgencyNewMessage />;
}

export function ApiTeamInbox() {
  const { capabilities } = useStaffConfig();
  return (
    <div className="flex min-w-0 flex-col gap-4">
      {capabilities.readExternal ? <StaffSectionNav current="team" /> : null}
      <InboxPage />
    </div>
  );
}

export function ApiThreadScreen({ id }: { id: string }) {
  const { capabilities } = useStaffConfig();
  if (!capabilities.readExternal) return <p role="alert" className="text-body text-fg-muted">Votre rôle ne donne pas accès aux conversations avec les locataires et les mandants.</p>;
  return <AgencyThreadView threadId={id} />;
}
