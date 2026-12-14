"use client";

import { LeaseBalanceCard, LeaseTenantRequests, bauxPaths, entryRefusal, useGestionNavigation, useLeases } from "@eguardimmo/gestion";
import { Alert, Button, Icon, KpiCard, KpiGrid, PageHeader, Tab, TabList, TabPanel, Tabs } from "@eguardimmo/ui";
import { Banknote, FilePlus, Pencil } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { Fragment, useState } from "react";
import { NotFoundState } from "@/components/ui/NotFoundState";
import { PillBadge } from "@/components/ui/PillBadge";
import { QueryState } from "@/components/ui/QueryState";
import { RowMenu } from "@/components/ui/RowMenu";
import { SectionCard } from "@/components/ui/SectionCard";
import { MandatesApiError } from "@/features/portefeuille/api/apiErrors";
import { localToday } from "@/features/portefeuille/api/listState";
import { amountText, dayText } from "@/features/portefeuille/api/reportingFormat";
import { plural } from "@/features/portefeuille/labels";
import { agenceRoutes } from "@/espace/routes";
import { formatDay } from "@/lib/dates";
import { LEASE_PHASE_TEXT, names, regimeText } from "../api/format";
import { useLeaseDetail, useLocation } from "../api/queries";
import type { LeaseDetail } from "../api/schemas";
import { ConditionsCard } from "./detail/ConditionsCard";
import { delayText, isRunning, nextActions, noticesHref } from "./detail/detailView";
import { DocumentsCard } from "./detail/DocumentsCard";
import { ExitCard } from "./detail/ExitCard";
import { InspectionsCard } from "./detail/InspectionsCard";
import { InstallmentsCard } from "./detail/InstallmentsCard";
import { NextActionsCard } from "./detail/NextActionsCard";
import { PartiesCard } from "./detail/PartiesCard";
import { acceptsEuroEntry, paymentHref, useLeaseActions } from "./LeaseActions";

export function BailDetailApiPage({ id }: { id: string }) {
  const query = useLeaseDetail(id);
  if (query.error instanceof MandatesApiError && query.error.kind === "not_found") {
    return <NotFoundState title="Bail introuvable" description="Il a peut-être été supprimé ou le lien est incorrect." backHref={agenceRoutes.baux} backLabel="Retour aux baux" />;
  }
  return (
    <QueryState query={query} label="Le bail">
      {(lease) => <LeaseSheet lease={lease} />}
    </QueryState>
  );
}

function LeaseKpis({ lease, todayIso }: { lease: LeaseDetail; todayIso: string }) {
  const { rent, debt, last_payment: lastPayment } = lease;
  const owed = debt?.amount ?? { amount: 0, currency: lease.currency };
  const owedDetail =
    debt !== null
      ? `${plural(debt.installments, "échéance impayée", "échéances impayées")} depuis le ${formatDay(debt.oldest_due_date)}`
      : lastPayment === null
        ? "Aucun paiement reçu"
        : `Dernier paiement le ${formatDay(lastPayment.received_on)}`;

  return (
    <KpiGrid>
      <KpiCard
        label="Loyer charges comprises"
        value={rent === null ? "—" : amountText(rent.total)}
        detail={rent === null ? "aucune condition en vigueur" : `${amountText(rent.rent)} de loyer et ${amountText(rent.charges)} de provisions`}
      />
      <KpiCard label="Reste dû" value={amountText(owed)} detail={owedDetail} {...(debt === null ? {} : { tone: "danger" as const })} />
      <KpiCard
        label="Prochaine révision"
        value={dayText(lease.next_revision_on)}
        detail={lease.next_revision_on === null ? "Aucune révision prévue" : lease.revision_index === null ? "Indexation du loyer" : `Indice ${lease.revision_index.toUpperCase()}`}
      />
      <KpiCard label="Fin du bail" value={dayText(lease.end_date)} detail={lease.phase === "ended" ? "Bail terminé" : lease.end_date === null ? "Sans terme" : delayText(todayIso, lease.end_date)} />
    </KpiGrid>
  );
}

function LeaseSheet({ lease }: { lease: LeaseDetail }) {
  const router = useRouter();
  const { writeToTenant } = useGestionNavigation();
  const { canWrite, canRecordPayment } = useLocation();
  const records = useLeases();
  const actions = useLeaseActions({ onDeleted: () => { router.push(agenceRoutes.baux); } });
  const [tab, setTab] = useState("resume");
  const todayIso = localToday();
  const record = records.data?.find((entry) => entry.id === lease.id);
  const euro = acceptsEuroEntry(lease);
  const running = isRunning(lease);
  const editable = canWrite && lease.phase !== "ended" && euro;
  const tenants = names(lease.tenants);
  const label = lease.unit === null ? tenants : `${lease.unit.reference}, ${tenants}`;
  const context = [
    tenants,
    lease.unit === null ? null : [lease.unit.reference, lease.mandant?.display_name].filter(Boolean).join(", "),
    regimeText(lease.regime_key),
    `du ${formatDay(lease.start_date)}${lease.end_date === null ? "" : ` au ${formatDay(lease.end_date)}`}`,
  ].filter((part) => part !== null);

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Baux", href: agenceRoutes.baux }, { label }]}
        title={
          <>
            {`Bail ${lease.reference}`}
            <PillBadge pill={LEASE_PHASE_TEXT[lease.phase]} />
            {running ? <PillBadge pill={lease.debt === null ? { tone: "success", label: "À jour" } : { tone: "danger", label: "Loyer en retard" }} /> : null}
          </>
        }
        subtitle={context.join(" · ")}
        actions={
          <>
            {writeToTenant
              ? lease.tenants.map((tenant) => (
                  <Fragment key={tenant.id}>
                    {writeToTenant({ partyId: tenant.id, partyName: tenant.display_name, leases: [{ id: lease.id, label: lease.reference }], defaultLeaseId: lease.id })}
                  </Fragment>
                ))
              : null}
            {editable ? (
              <Button asChild variant="secondary">
                <Link href={bauxPaths.edit(lease.id)}>
                  <Icon icon={Pencil} />
                  Modifier
                </Link>
              </Button>
            ) : null}
            {canWrite && running ? (
              <Button asChild variant="secondary">
                <Link href={noticesHref(lease)}>
                  <Icon icon={FilePlus} />
                  Émettre l’avis d’échéance
                </Link>
              </Button>
            ) : null}
            {canRecordPayment && running ? (
              <Button asChild>
                <Link href={paymentHref(lease)}>
                  <Icon icon={Banknote} />
                  Enregistrer un paiement
                </Link>
              </Button>
            ) : null}
            <RowMenu label="Plus d’actions sur le bail" items={actions.itemsFor(lease, { withOpen: false })} />
          </>
        }
      />

      {lease.phase !== "ended" && !euro ? <Alert tone="info" title="Modification indisponible">{entryRefusal(lease.currency)}</Alert> : null}
      {lease.phase === "notice" && lease.notice !== null ? (
        <Alert tone="warning" title={`Préavis reçu le ${formatDay(lease.notice.received_on)}${lease.notice.departure_on === null ? "" : `, départ le ${formatDay(lease.notice.departure_on)}`}.`}>
          <div className="mt-1">
            <Button asChild variant="secondary" size="sm">
              <Link href={bauxPaths.exit(lease.id)}>Suivre la sortie</Link>
            </Button>
          </div>
        </Alert>
      ) : null}

      <Tabs value={tab} defaultValue="resume" onValueChange={setTab}>
        <TabList aria-label="Sections du bail">
          <Tab value="resume">Résumé</Tab>
          <Tab value="echeances" count={lease.installments.total}>Échéances</Tab>
          <Tab value="documents" count={lease.counts.documents}>Documents</Tab>
          <Tab value="edl" count={lease.counts.inspections}>États des lieux</Tab>
          <Tab value="sortie">Sortie</Tab>
        </TabList>

        <TabPanel value="resume" className="flex min-w-0 flex-col gap-3 pt-2">
          <LeaseKpis lease={lease} todayIso={todayIso} />
          <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
            <div className="flex min-w-0 flex-col gap-3">
              <ConditionsCard lease={lease} record={record} editable={editable} />
              <InstallmentsCard lease={lease} todayIso={todayIso} preview onSeeAll={() => { setTab("echeances"); }} />
              <DocumentsCard lease={lease} preview onSeeAll={() => { setTab("documents"); }} />
            </div>
            <div className="flex min-w-0 flex-col gap-3">
              <PartiesCard lease={lease} />
              <NextActionsCard actions={nextActions(lease, todayIso, canWrite)} />
              <LeaseBalanceCard leaseId={lease.id} />
              <LeaseTenantRequests leaseId={lease.id} />
              {record === undefined || record.note === "" ? null : (
                <SectionCard title="Note">
                  <p className="text-body text-fg-muted">{record.note}</p>
                </SectionCard>
              )}
            </div>
          </div>
        </TabPanel>
        <TabPanel value="echeances" className="pt-2">
          <InstallmentsCard
            lease={lease}
            todayIso={todayIso}
            preview={false}
            scheduleHref={
              lease.phase === "draft" ? undefined : (
                <Button asChild variant="secondary" size="sm">
                  <Link href={bauxPaths.schedule(lease.id)}>Échéancier</Link>
                </Button>
              )
            }
          />
        </TabPanel>
        <TabPanel value="documents" className="pt-2">
          <DocumentsCard lease={lease} preview={false} />
        </TabPanel>
        <TabPanel value="edl" className="pt-2">
          <InspectionsCard lease={lease} />
        </TabPanel>
        <TabPanel value="sortie" className="pt-2">
          <ExitCard lease={lease} />
        </TabPanel>
      </Tabs>
      {actions.dialogs}
    </>
  );
}
