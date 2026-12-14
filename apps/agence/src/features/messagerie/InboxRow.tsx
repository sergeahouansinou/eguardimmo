"use client";

import { formatDayMonthTime, previewOf, useStaffConfig } from "@eguardimmo/messagerie";
import { Avatar, Badge, Icon, IconButton, Menu, MenuContent, MenuItem, MenuTrigger, Tooltip, cx } from "@eguardimmo/ui";
import { Archive, Ellipsis, MailCheck, Paperclip } from "lucide-react";
import type { InboxThread, PartyType } from "./inboxSource";

const PARTY_TYPE_LABELS: Record<PartyType, string> = {
  individual: "Particulier",
  civil_company: "Société civile",
  joint_ownership: "Indivision",
  company: "Société",
};

const initials = (name: string): string =>
  name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((word) => word.charAt(0))
    .join("");

function contextOf(thread: InboxThread): string | null {
  if (thread.kind === "tenant") return thread.lease?.reference ?? null;
  return thread.partyType === null ? null : PARTY_TYPE_LABELS[thread.partyType];
}

export interface InboxRowProps {
  thread: InboxThread;
  onRead: (thread: InboxThread) => void;
  onArchive: (thread: InboxThread) => void;
}

export function InboxRow({ thread, onRead, onArchive }: InboxRowProps) {
  const { Link, routes } = useStaffConfig();
  const name = thread.party.name ?? "Contact";
  const caption = [contextOf(thread), thread.subject, previewOf(thread)].filter(Boolean).join(" · ");
  return (
    <li className="flex min-w-0 items-center border-t border-line first:border-t-0">
      <Link
        href={routes.thread(thread.id)}
        className="flex min-h-11 min-w-0 flex-1 items-center gap-2 py-2 pr-1 pl-4 hover:bg-muted/50 focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-focus"
      >
        <Avatar initials={initials(name)} size="md" />
        <span className="flex min-w-0 flex-1 flex-col">
          <span className="flex min-w-0 flex-wrap items-center gap-x-1.5 gap-y-0.5">
            {thread.unread ? <span className="sr-only">Non lu, </span> : null}
            <b className={cx("min-w-0 truncate text-body text-fg", thread.unread ? "font-bold" : "font-medium")}>{name}</b>
            {thread.awaitingReply ? <Badge tone="info">À répondre</Badge> : null}
            {thread.status === "closed" ? <Badge tone="warning">Fermée</Badge> : null}
            {thread.mutedUntil !== null ? <Badge tone="warning">Restreinte</Badge> : null}
            {thread.hasAttachments ? <Icon icon={Paperclip} size={14} label="Pièce jointe" className="text-fg-subtle" /> : null}
            {thread.assignee ? <span className="text-caption text-fg-subtle">{`Assignée à ${thread.assignee.name ?? "un membre"}`}</span> : null}
          </span>
          <span className="truncate text-caption text-fg-subtle">{caption}</span>
        </span>
        <span className="flex shrink-0 flex-col items-end gap-0.5 sm:flex-row sm:items-center sm:gap-2">
          <Badge tone={thread.kind === "owner" ? "info" : "neutral"}>{thread.kind === "owner" ? "Mandant" : "Locataire"}</Badge>
          <time dateTime={thread.lastMessageAt} className="text-caption whitespace-nowrap text-fg-subtle">
            {formatDayMonthTime(thread.lastMessageAt)}
          </time>
          <span aria-hidden="true" className={cx("size-2 shrink-0 rounded-full", thread.unread ? "bg-action" : "bg-transparent")} />
        </span>
      </Link>
      <span className="flex shrink-0 px-1">
        <Menu>
          <Tooltip content="Actions">
            <MenuTrigger asChild>
              <IconButton label={`Actions pour ${thread.subject}`} icon={Ellipsis} />
            </MenuTrigger>
          </Tooltip>
          <MenuContent>
            {thread.unread ? (
              <MenuItem icon={MailCheck} onSelect={() => { onRead(thread); }}>
                Marquer comme lu
              </MenuItem>
            ) : null}
            <MenuItem icon={Archive} onSelect={() => { onArchive(thread); }}>
              Archiver
            </MenuItem>
          </MenuContent>
        </Menu>
      </span>
    </li>
  );
}
