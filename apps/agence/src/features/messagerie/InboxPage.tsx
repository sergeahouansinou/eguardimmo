"use client";

import { staffErrorMessage, useStaffConfig, useStaffMarkThread, useStaffUnread } from "@eguardimmo/messagerie";
import { Alert, Button, EmptyState, FilterBar, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, Select, Skeleton } from "@eguardimmo/ui";
import { Mail, Megaphone, PenLine } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { agenceRoutes } from "@/espace/routes";
import { useDebounced } from "@/features/portefeuille/api/listState";
import { InboxRow } from "./InboxRow";
import { useUnifiedInbox } from "./inboxSource";
import type { InboxKpis, InboxTab, InboxThread } from "./inboxSource";
import { useMandantPeople } from "./people";

const INBOX_SUBTITLE = "Échanges avec les mandants et les locataires, rattachés au mandat ou au bail.";
const ALL_MANDANTS = "all";
const PAGE_SIZES = [25, 50, 100];

export function responseDelayText(minutes: number | null): string {
  if (minutes === null) return "—";
  if (minutes < 60) return `${String(minutes)} min`;
  if (minutes < 48 * 60) return `${String(Math.round(minutes / 60))} h`;
  return `${String(Math.round(minutes / (24 * 60)))} j`;
}

function InboxFiguresRow({ kpis }: { kpis: InboxKpis }) {
  const { unread, stale, response_time: response } = kpis;
  const oldest = stale.oldest;
  return (
    <KpiGrid>
      <KpiCard label="Messages non lus" value={unread.total} detail={`dont ${String(unread.tenant)} de locataires`} />
      <KpiCard
        label="Sans réponse depuis 48 h"
        value={stale.count}
        tone={stale.count > 0 ? "danger" : "default"}
        detail={oldest === null ? "Aucune conversation en attente" : [oldest.party_name ?? "Contact", oldest.lease?.reference].filter(Boolean).join(", ")}
      />
      <KpiCard
        label="Délai moyen de réponse"
        value={responseDelayText(response.average_minutes)}
        detail={`sur les ${String(response.window_days)} derniers jours`}
      />
    </KpiGrid>
  );
}

export function AgencyInboxPage() {
  const { capabilities, routes } = useStaffConfig();
  const withOwners = capabilities.kinds.includes("owner");
  const [tab, setTab] = useState<InboxTab>("all");
  const [search, setSearch] = useState("");
  const [mandant, setMandant] = useState(ALL_MANDANTS);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [failure, setFailure] = useState<string | null>(null);
  const needle = useDebounced(search.trim(), 300);
  const inbox = useUnifiedInbox({ tab, q: needle, mandant: mandant === ALL_MANDANTS ? null : mandant, page, perPage });
  const mandants = useMandantPeople(withOwners);
  const mark = useStaffMarkThread();
  const teamUnread = useStaffUnread()?.internal ?? 0;

  const data = inbox.data;
  const meta = data?.meta;
  const filtered = needle !== "" || mandant !== ALL_MANDANTS;
  const tabs = [
    { value: "all", label: "Tous", count: meta?.tabs.all },
    { value: "unread", label: "Non lus", count: meta?.tabs.unread },
    ...(withOwners ? [{ value: "owner", label: "Mandants", count: meta?.tabs.owner }] : []),
    { value: "tenant", label: "Locataires", count: meta?.tabs.tenant },
  ];

  const act = (thread: InboxThread, change: { read?: boolean; archived?: boolean }) => {
    setFailure(null);
    mark.mutate({ id: thread.id, ...change }, { onError: (error) => { setFailure(staffErrorMessage(error)); } });
  };

  let content;
  if (data === undefined) {
    content = inbox.isError ? (
      <Alert tone="danger" title={staffErrorMessage(inbox.error)} className="m-4">
        <Button variant="secondary" size="sm" className="mt-2" onClick={() => { void inbox.refetch(); }}>Réessayer</Button>
      </Alert>
    ) : (
      <div role="status" aria-label="Chargement des conversations" className="flex flex-col gap-2 p-4">
        <Skeleton shape="block" className="h-11" />
        <Skeleton shape="block" className="h-11" />
        <Skeleton shape="block" className="h-11" />
      </div>
    );
  } else if (data.threads.length === 0) {
    content = (
      <EmptyState
        icon={Mail}
        title={filtered ? "Aucune conversation ne correspond à votre recherche" : tab === "all" ? "Aucune conversation" : "Aucune conversation ici"}
        description={filtered ? "Essayez un autre nom, objet ou mandant." : "Les échanges avec les mandants et les locataires apparaissent ici."}
      />
    );
  } else {
    content = (
      <ul aria-label="Conversations">
        {data.threads.map((thread) => (
          <InboxRow key={thread.id} thread={thread} onRead={(item) => { act(item, { read: true }); }} onArchive={(item) => { act(item, { archived: true }); }} />
        ))}
      </ul>
    );
  }

  const first = meta && meta.total > 0 ? (meta.page - 1) * meta.per_page + 1 : 0;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Suivi" }, { label: "Messages" }]}
        title="Messages"
        subtitle={INBOX_SUBTITLE}
        actions={
          <>
            <Button asChild variant="secondary">
              <Link href={agenceRoutes.campagneNew}>
                <Icon icon={Megaphone} />
                Nouvelle campagne
              </Link>
            </Button>
            <Button asChild>
              <Link href={agenceRoutes.messageNew}>
                <Icon icon={PenLine} />
                Nouveau message
              </Link>
            </Button>
          </>
        }
      />
      {meta ? <InboxFiguresRow kpis={meta.kpis} /> : null}
      {failure ? <Alert tone="danger" title="Action impossible">{failure}</Alert> : null}
      <ListCard aria-label="Boîte de réception">
        <ListTabs
          label="Filtrer les conversations"
          tabs={tabs}
          value={tab}
          onValueChange={(value) => {
            setTab(value === "unread" || value === "owner" || value === "tenant" ? value : "all");
            setPage(1);
          }}
          end={
            <>
              <Button asChild variant="ghost" size="sm">
                <Link href={routes.section(tab === "owner" ? "owner" : "tenant")}>À répondre, envoyés, archivés</Link>
              </Button>
              <Button asChild variant="ghost" size="sm">
                <Link href={routes.section("team")}>{teamUnread > 0 ? `Équipe (${String(teamUnread)})` : "Équipe"}</Link>
              </Button>
            </>
          }
        >
          <FilterBar>
            <ListSearch
              label="Rechercher une conversation"
              placeholder="Nom, objet du message"
              value={search}
              onChange={(value) => { setSearch(value); setPage(1); }}
            />
            {withOwners ? (
              <Select
                label="Mandant"
                hideLabel
                searchable
                searchPlaceholder="Rechercher un mandant"
                placeholder="Mandant : Tous"
                className="w-full sm:w-56"
                value={mandant}
                options={[
                  { value: ALL_MANDANTS, label: "Mandant : Tous" },
                  ...(mandants.data ?? []).map((person) => ({ value: person.id, label: `Mandant : ${person.name}` })),
                ]}
                onValueChange={(value) => { setMandant(value); setPage(1); }}
                {...(mandants.isError ? { error: "La liste des mandants n’a pas pu être chargée." } : {})}
              />
            ) : null}
          </FilterBar>
          {content}
          {meta ? (
            <ListFooter
              summary={meta.total === 0 ? "0 conversation" : `${String(first)} à ${String(first + data.threads.length - 1)} sur ${String(meta.total)}`}
              pageSize={perPage}
              pageSizes={PAGE_SIZES}
              onPageSizeChange={(size) => { setPerPage(size); setPage(1); }}
              page={meta.page}
              hasPrevious={meta.page > 1}
              hasNext={meta.page < meta.last_page}
              onPrevious={() => { setPage(meta.page - 1); }}
              onNext={() => { setPage(meta.page + 1); }}
            />
          ) : null}
        </ListTabs>
      </ListCard>
    </>
  );
}
