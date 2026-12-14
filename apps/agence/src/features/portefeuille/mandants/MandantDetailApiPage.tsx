"use client";

import { StaffWriteButton } from "@eguardimmo/messagerie";
import { Badge, Button, Icon, KpiCard, KpiGrid, PageHeader, Tab, TabList, TabPanel, Tabs } from "@eguardimmo/ui";
import { CircleAlert, Contact, FilePlus, Pencil, Wallet } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { KeyValueList } from "@/components/ui/KeyValueList";
import { ListRow } from "@/components/ui/ListRow";
import { NotFoundState } from "@/components/ui/NotFoundState";
import { QueryState } from "@/components/ui/QueryState";
import { RowMenu } from "@/components/ui/RowMenu";
import { SectionCard } from "@/components/ui/SectionCard";
import { agenceRoutes, mandatHref } from "@/espace/routes";
import { formatDay, monthName } from "@/lib/dates";
import { MandatesApiError } from "../api/apiErrors";
import { MANDATE_STATE_TEXT, addressText, amountText, dayText, feeBaseText, feeLabel, mandantLegalText, tenantsText, unitCountText } from "../api/reportingFormat";
import { useMandantOverview, useReporting } from "../api/reportingQueries";
import type { MandantOverview } from "../api/reportingSchemas";
import { plural } from "../labels";
import { LettingsTable, PayoutList, ReportingDocumentList } from "../mandats/ReportingLists";
import { OwnerAccessSection } from "./ownerAccess/OwnerAccessSection";
import { useOwnerAccessState } from "./ownerAccess/queries";

type TabValue = "resume" | "biens" | "mandats" | "reversements" | "documents";

const RUNNING: readonly string[] = ["active", "to_renew", "suspended", "notice"];

const maskedPhone = (phone: string): string => `${phone.slice(0, 4).trim()} •• •• ${phone.replace(/\D/g, "").slice(-4)}`;

export function MandantDetailApiPage({ id }: { id: string }) {
  const query = useMandantOverview(id);
  if (query.error instanceof MandatesApiError && query.error.kind === "not_found") {
    return <NotFoundState title="Mandant introuvable" description="Ce contact n'existe pas ou n'a encore aucun mandat." backHref={agenceRoutes.mandants} backLabel="Retour aux mandants" />;
  }
  return (
    <QueryState query={query} label="La fiche du mandant">
      {(overview) => <MandantDetail overview={overview} />}
    </QueryState>
  );
}

function accessText(state: ReturnType<typeof useOwnerAccessState>): string {
  if (!state.data) return state.isError ? "Accès non vérifié" : "Vérification en cours";
  if (state.data.accesses.length > 0) return "Espace propriétaire actif";
  return state.data.invitations.length > 0 ? "Invitation en attente" : "Espace propriétaire non activé";
}

function MandantDetail({ overview }: { overview: MandantOverview }) {
  const { mandant, counts, month, payable, overdue, units, mandates, payouts, documents } = overview;
  const { canWrite } = useReporting();
  const access = useOwnerAccessState(mandant.id);
  const [tab, setTab] = useState<TabValue>("resume");
  const running = mandates.filter((mandate) => RUNNING.includes(mandate.state));
  const main = running[0];
  const contactHref = `${agenceRoutes.contacts}/${mandant.id}`;
  const monthLabel = monthName(`${month.month}-01`);
  const legal = mandantLegalText(mandant);
  const subtitle = [legal, mandant.since === null ? null : `Mandant depuis le ${formatDay(mandant.since)}`, unitCountText(counts.units)].filter(Boolean).join(" · ");
  const fee = main?.fee ?? null;
  const lateText = overdue.items.map((item) => `${item.unit.reference}, ${plural(item.days_late, "jour", "jours")}`).join(" · ");

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Mandants", href: agenceRoutes.mandants }, { label: mandant.display_name }]}
        title={
          <>
            {mandant.display_name}
            <Badge tone={main ? "success" : "neutral"}>{main ? "Mandat actif" : mandant.is_archived ? "Archivé" : "Sans mandat actif"}</Badge>
            {overdue.items.length > 0 ? <Badge tone="danger">{plural(overdue.items.length, "impayé", "impayés")}</Badge> : null}
          </>
        }
        subtitle={subtitle}
        actions={
          <>
            <StaffWriteButton
              variant="secondary"
              target={{
                kind: "owner",
                partyId: mandant.id,
                partyName: mandant.display_name,
                links: mandates.map((mandate) => ({ id: mandate.id, label: `Mandat ${mandate.reference}` })),
                ...(main ? { defaultLinkId: main.id } : {}),
              }}
            />
            {canWrite ? (
              <Button variant="secondary" asChild>
                <Link href={contactHref}>
                  <Icon icon={Pencil} />
                  Modifier
                </Link>
              </Button>
            ) : null}
            {canWrite && payable !== null && payable.amount.amount > 0 ? (
              <Button asChild>
                <Link href={agenceRoutes.reversementLot}>
                  <Icon icon={Wallet} />
                  Préparer le reversement
                </Link>
              </Button>
            ) : null}
            <RowMenu
              label="Plus d'actions sur le mandant"
              items={[
                ...(canWrite ? [{ id: "mandat", label: "Nouveau mandat", icon: FilePlus, href: `${agenceRoutes.mandatNew}?mandant=${mandant.id}` }] : []),
                { id: "contact", label: "Voir la fiche contact", icon: Contact, href: contactHref },
              ]}
            />
          </>
        }
      />

      <Tabs value={tab} defaultValue="resume" onValueChange={(next) => { setTab(next as TabValue); }}>
        <TabList aria-label="Sections de la fiche mandant">
          <Tab value="resume">Résumé</Tab>
          <Tab value="biens" count={counts.units}>Biens</Tab>
          <Tab value="mandats" count={counts.mandates}>Mandats</Tab>
          <Tab value="reversements" count={counts.payouts}>Reversements</Tab>
          <Tab value="documents" count={counts.documents}>Documents</Tab>
        </TabList>

        <TabPanel value="resume" className="flex min-w-0 flex-col gap-3">
          <KpiGrid>
            <KpiCard label={`Loyers encaissés, ${monthLabel}`} value={amountText(month.collected)} detail={`sur ${amountText(month.called)} appelés`} />
            <KpiCard
              label="Honoraires du mois"
              value={month.fees_estimate === null ? "—" : amountText(month.fees_estimate.total)}
              detail={month.fees_estimate === null ? "aucune estimation possible" : `estimation, ${feeLabel(fee)} ${feeBaseText(fee)}`.trim()}
            />
            <KpiCard
              label={payable?.next_payout_on ? `À reverser le ${formatDay(payable.next_payout_on)}` : "À reverser"}
              value={payable === null ? "Non disponible" : amountText(payable.amount)}
              detail={payable === null ? "les fonds des mandants ne sont pas activés" : payable.in_transit.amount > 0 ? `${amountText(payable.in_transit)} en cours de virement` : "après honoraires"}
            />
            <KpiCard label="Impayé" value={amountText(overdue.total)} detail={lateText || "aucun loyer en retard"} {...(overdue.items.length > 0 ? { tone: "danger" as const } : {})} />
          </KpiGrid>

          <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
            <div className="flex min-w-0 flex-col gap-3">
              <SectionCard title="Biens sous mandat" action={<Button variant="link" onClick={() => { setTab("biens"); }}>{`Tout voir, ${String(counts.units)}`}</Button>}>
                <LettingsTable lettings={units} label="Biens sous mandat du mandant" collectedLabel={`Encaissé en ${monthLabel}`} />
              </SectionCard>
              <SectionCard title="Derniers reversements" action={<Button variant="link" onClick={() => { setTab("reversements"); }}>{`Tout voir, ${String(counts.payouts)}`}</Button>}>
                <PayoutList payouts={payouts} limit={3} />
              </SectionCard>
              <SectionCard title="Documents" action={<Button variant="link" onClick={() => { setTab("documents"); }}>{`Tout voir, ${String(counts.documents)}`}</Button>}>
                <ReportingDocumentList documents={documents} limit={2} />
              </SectionCard>
            </div>
            <div className="flex min-w-0 flex-col gap-3">
              {main ? (
                <SectionCard title="Mandat" action={<Button variant="link" asChild><Link href={mandatHref(main.id)}>Ouvrir</Link></Button>}>
                  <KeyValueList
                    items={[
                      { label: "Numéro", value: main.reference },
                      { label: "Honoraires", value: `${feeLabel(main.fee)} ${feeBaseText(main.fee)}`.trim() },
                      { label: "Reversement", value: main.payout_day === null ? "—" : `Le ${String(main.payout_day)} de chaque mois` },
                      { label: "Prise d'effet", value: formatDay(main.start_date) },
                      { label: "Échéance", value: dayText(main.end_date) },
                    ]}
                  />
                </SectionCard>
              ) : null}
              <SectionCard title="Coordonnées" {...(canWrite ? { action: <Button variant="link" asChild><Link href={contactHref}>Modifier</Link></Button> } : {})}>
                <KeyValueList
                  items={[
                    { label: "E-mail", value: mandant.email ?? "—" },
                    { label: "Mobile", value: mandant.phone === null ? "—" : maskedPhone(mandant.phone) },
                    { label: "Adresse", value: mandant.address === null ? "—" : addressText(mandant.address) },
                    { label: "Reversement", value: mandant.iban_last4 === null ? "Aucun IBAN" : `IBAN •••• ${mandant.iban_last4}` },
                    { label: "Accès", value: accessText(access) },
                  ]}
                />
              </SectionCard>
              <OwnerAccessSection partyId={mandant.id} mandantName={mandant.display_name} mandantKind={mandant.type === "individual" ? "particulier" : "societe"} canWrite={canWrite} />
              {overdue.items.length > 0 ? (
                <SectionCard title="Impayé en cours" action={<Button variant="link" asChild><Link href={agenceRoutes.impayes}>{`Tout voir, ${String(overdue.items.length)}`}</Link></Button>}>
                  {overdue.items.map((item) => (
                    <ListRow
                      key={item.lease.id}
                      icon={CircleAlert}
                      tone="danger"
                      title={`${item.unit.reference}, ${tenantsText(item.tenants)}`}
                      caption={`Échéance du ${formatDay(item.oldest_due_date)}`}
                      trailing={<strong className="tabular-nums text-fg">{amountText(item.amount)}</strong>}
                    />
                  ))}
                </SectionCard>
              ) : null}
            </div>
          </div>
        </TabPanel>

        <TabPanel value="biens">
          <SectionCard title="Biens sous mandat">
            <LettingsTable lettings={units} label="Lots sous mandat du mandant" collectedLabel={`Encaissé en ${monthLabel}`} />
          </SectionCard>
        </TabPanel>
        <TabPanel value="mandats">
          <SectionCard title="Mandats">
            {mandates.map((mandate) => (
              <ListRow
                key={mandate.id}
                title={<Link href={mandatHref(mandate.id)} className="hover:underline">{`Mandat ${mandate.reference}`}</Link>}
                caption={`Du ${formatDay(mandate.start_date)} au ${dayText(mandate.end_date)} · ${unitCountText(mandate.unit_count)}`}
                trailing={<Badge tone={MANDATE_STATE_TEXT[mandate.state].tone}>{MANDATE_STATE_TEXT[mandate.state].label}</Badge>}
              />
            ))}
          </SectionCard>
        </TabPanel>
        <TabPanel value="reversements">
          <SectionCard title="Reversements">
            <PayoutList payouts={payouts} />
          </SectionCard>
        </TabPanel>
        <TabPanel value="documents">
          <SectionCard title="Documents">
            <ReportingDocumentList documents={documents} />
          </SectionCard>
        </TabPanel>
      </Tabs>
    </>
  );
}
