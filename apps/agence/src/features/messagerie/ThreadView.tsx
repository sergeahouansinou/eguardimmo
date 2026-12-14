"use client";

import { StaffThreadPage, formatDate, formatFileSize, staffKindCopy, useStaffConfig } from "@eguardimmo/messagerie";
import type { StaffThreadParts } from "@eguardimmo/messagerie";
import { Badge, Button, Icon, PageHeader } from "@eguardimmo/ui";
import { FileText, KeyRound, Wrench } from "lucide-react";
import Link from "next/link";
import { SectionCard } from "@/components/ui/SectionCard";
import { agenceRoutes, bailHref, mandatHref } from "@/espace/routes";
import { roundedAmountText } from "@/features/portefeuille/api/reportingFormat";
import { useThreadIntervention, useThreadLease } from "./threadContext";

const PRIORITY_WORDS = { urgent: "urgente", normal: "normale", low: "basse" } as const;
const AGENCY_REPLY_PLACEHOLDER = "Votre réponse, par exemple : le plombier passe lundi 16 novembre.";

function Fact({ term, value }: { term: string; value: string }) {
  return (
    <>
      <dt className="text-fg-subtle">{term}</dt>
      <dd className="min-w-0 text-fg tabular-nums [overflow-wrap:anywhere]">{value}</dd>
    </>
  );
}

function ThreadLayout({ thread, toolbar, notices, log, reply, download }: StaffThreadParts) {
  const tenant = thread.kind === "tenant";
  const leaseId = tenant ? (thread.lease?.id ?? null) : null;
  const lease = useThreadLease(leaseId);
  const unit = lease.data?.unit ?? null;
  const intervention = useThreadIntervention(leaseId, unit?.id ?? null);
  const name = thread.party.name ?? "Contact";
  const role = staffKindCopy[thread.kind].counterpartBadge;
  const mandant = tenant ? (lease.data?.mandant?.display_name ?? null) : name;
  const mandate = tenant ? (lease.data?.mandate ?? null) : thread.mandate;
  const rent = lease.data?.rent ?? null;
  const debt = lease.data?.debt ?? null;
  const open = intervention.data ?? null;
  const subtitle = tenant
    ? [unit ? `${unit.reference}, ${unit.property.name}` : null, mandant ? `mandant ${mandant}` : null].filter(Boolean).join(" · ")
    : (thread.mandate?.reference ?? "");
  const files = thread.sharedAttachments ?? [];

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Messages", href: agenceRoutes.messages }, { label: name }]}
        title={
          <>
            {name}
            <Badge tone={tenant ? "neutral" : "info"}>{role}</Badge>
          </>
        }
        {...(subtitle ? { subtitle } : {})}
        actions={
          <>
            {tenant && thread.lease ? (
              <Button asChild variant="ghost">
                <Link href={bailHref(thread.lease.id)}>
                  <Icon icon={KeyRound} />
                  Ouvrir le bail
                </Link>
              </Button>
            ) : null}
            {!tenant && thread.mandate ? (
              <Button asChild variant="ghost">
                <Link href={mandatHref(thread.mandate.id)}>
                  <Icon icon={KeyRound} />
                  Ouvrir le mandat
                </Link>
              </Button>
            ) : null}
            {open ? (
              <Button asChild variant="secondary">
                <Link href={`${agenceRoutes.interventions}/${open.id}`}>
                  <Icon icon={Wrench} />
                  Voir l’intervention
                </Link>
              </Button>
            ) : null}
          </>
        }
      />
      <div className="grid min-w-0 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <section aria-label="Conversation" className="flex min-w-0 flex-col gap-3 rounded-lg border border-line bg-surface p-3">
          <div className="flex flex-wrap items-center gap-2">
            <h2 className="text-body-strong font-semibold text-fg [overflow-wrap:anywhere]">{thread.subject}</h2>
            {thread.status === "closed" ? <Badge tone="warning">Fermée</Badge> : <Badge tone="success">Ouverte</Badge>}
            {thread.archived ? <Badge>Archivée</Badge> : null}
            {thread.mutedUntil !== null ? <Badge tone="warning">Restreinte</Badge> : null}
          </div>
          {notices}
          {log}
          {reply}
        </section>
        <aside className="flex min-w-0 flex-col gap-3">
          <SectionCard title="Contexte">
            {lease.isError ? (
              <div role="alert" className="flex flex-col items-start gap-2">
                <p className="text-body text-fg-muted">Le contexte du bail n’a pas pu être chargé.</p>
                <Button variant="secondary" size="sm" onClick={() => { void lease.refetch(); }}>Réessayer</Button>
              </div>
            ) : null}
            <dl className="grid grid-cols-[6.25rem_minmax(0,1fr)] gap-x-3 gap-y-1.5 text-body">
              {!tenant ? <Fact term="Mandant" value={name} /> : null}
              {tenant && unit ? <Fact term="Bien" value={unit.reference} /> : null}
              {tenant && thread.lease?.reference ? <Fact term="Bail" value={thread.lease.reference} /> : null}
              {tenant && mandant ? <Fact term="Mandant" value={mandant} /> : null}
              {mandate?.reference ? <Fact term="Mandat" value={mandate.reference} /> : null}
              {rent ? (
                <Fact
                  term="Loyer"
                  value={`${roundedAmountText(rent.total)}${debt ? `, impayé ${String(debt.days_late)} jour${debt.days_late > 1 ? "s" : ""}` : ""}`}
                />
              ) : null}
              {open ? <Fact term="Intervention" value={`${open.title}, ${PRIORITY_WORDS[open.priority]}`} /> : null}
              {intervention.isError ? <Fact term="Intervention" value="Non vérifiable pour le moment" /> : null}
              {tenant && intervention.data === null ? <Fact term="Intervention" value="Aucune en cours" /> : null}
            </dl>
          </SectionCard>
          <SectionCard title="Pièces jointes">
            {files.length === 0 ? (
              <p className="text-body text-fg-subtle">Aucune pièce jointe dans cette conversation.</p>
            ) : (
              <ul>
                {files.map((file) => (
                  <li key={file.id} className="flex min-h-11 items-center gap-2 border-t border-line py-2 first:border-t-0">
                    <Icon icon={FileText} className="shrink-0 text-fg-subtle" />
                    <span className="flex min-w-0 flex-1 flex-col">
                      <b className="truncate text-body font-medium text-fg">{file.name}</b>
                      <span className="text-caption text-fg-subtle">{`${formatDate(file.sentAt)} · ${formatFileSize(file.sizeBytes)}`}</span>
                    </span>
                    <Button variant="ghost" size="sm" aria-label={`Ouvrir ${file.name}`} onClick={() => { download(file); }}>
                      Ouvrir
                    </Button>
                  </li>
                ))}
              </ul>
            )}
          </SectionCard>
          <SectionCard title="Suivi de la conversation">{toolbar}</SectionCard>
        </aside>
      </div>
    </>
  );
}

export function AgencyThreadView({ threadId }: { threadId: string }) {
  const { organizationKind } = useStaffConfig();
  return (
    <StaffThreadPage
      threadId={threadId}
      layout={{
        ...(organizationKind === "agency" ? { replyPlaceholder: AGENCY_REPLY_PLACEHOLDER } : {}),
        render: (parts) => <ThreadLayout {...parts} />,
      }}
    />
  );
}
