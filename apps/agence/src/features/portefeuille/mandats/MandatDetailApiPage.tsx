"use client";

import { StaffWriteButton } from "@eguardimmo/messagerie";
import { Alert, Avatar, Badge, Button, Icon, KpiCard, KpiGrid, PageHeader, Tab, TabList, TabPanel, Tabs } from "@eguardimmo/ui";
import { Download, FilePlus, Pencil } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { KeyValueList } from "@/components/ui/KeyValueList";
import { ListRow } from "@/components/ui/ListRow";
import { NotFoundState } from "@/components/ui/NotFoundState";
import { PillBadge } from "@/components/ui/PillBadge";
import { QueryState } from "@/components/ui/QueryState";
import { SectionCard } from "@/components/ui/SectionCard";
import { agenceRoutes, mandantHref, mandatAvenantHref, mandatTerminationHref } from "@/espace/routes";
import { formatDay, relativeMonths } from "@/lib/dates";
import { formatEuros } from "@/lib/money";
import { initialsOf } from "@/lib/text";
import { amountText, dayText, mandantLegalText, unitCountText } from "../api/reportingFormat";
import { useMandateOverview } from "../api/reportingQueries";
import type { MandateOverview } from "../api/reportingSchemas";
import { termsEvents } from "../detailItems";
import { MANDAT_STATE_PILLS, TERMS_MISSING_LABEL, currencyOfMandat, feeText, payoutText, plural } from "../labels";
import { useMandatDetail, usePortefeuille, usePortefeuilleAccess } from "../queries";
import type { Mandat } from "../schemas";
import { isOperational, mandatState } from "../selectors";
import type { Portefeuille } from "../selectors";
import { useOwnerAccessState } from "../mandants/ownerAccess/queries";
import { EventList } from "../shared/EventList";
import { ConditionsDialog } from "./ConditionsDialog";
import { EndRequestNotice } from "./EndRequestNotice";
import { MandatDocumentsPanel } from "./MandatDocumentsPanel";
import { MandatMenu } from "./MandatMenu";
import { MandatUnitsPanel } from "./MandatUnitsPanel";
import { RenewMandatDialog } from "./RenewMandatDialog";
import { LettingsTable, PayoutList, ReportingDocumentList, useDocumentDownload } from "./ReportingLists";

type TabValue = "resume" | "biens" | "reversements" | "documents" | "historique";

const HISTORY_TITLES: Record<MandateOverview["history"][number]["type"], string> = {
  signed: "Mandat signé",
  amended: "Avenant",
  unit_added: "Bien ajouté au mandat",
  unit_ended: "Bien retiré du mandat",
  notice_given: "Préavis notifié",
  end: "Fin du mandat",
  payout_executed: "Reversement exécuté",
};

function HistoryList({ overview, limit }: { overview: MandateOverview; limit?: number }) {
  if (overview.history.length === 0) return <p className="text-caption text-fg-subtle">Aucune activité pour le moment.</p>;
  return (
    <>
      {overview.history.slice(0, limit).map((event) => {
        const unit = overview.units.find((letting) => letting.unit.id === event.unit_id)?.unit.reference;
        return (
          <ListRow
            key={`${event.type}-${event.date}-${event.unit_id ?? ""}-${event.batch_number ?? ""}`}
            title={[HISTORY_TITLES[event.type], unit].filter(Boolean).join(", ")}
            caption={[formatDay(event.date), event.batch_number, event.amount === null ? null : amountText(event.amount)].filter(Boolean).join(" · ")}
          />
        );
      })}
    </>
  );
}

export function MandatDetailApiPage({ id }: { id: string }) {
  const portefeuille = usePortefeuille();
  return (
    <QueryState query={portefeuille} label="Le mandat">
      {(index) => <Loader index={index} id={id} />}
    </QueryState>
  );
}

function Loader({ index, id }: { index: Portefeuille; id: string }) {
  if (!index.mandat(id)) {
    return <NotFoundState title="Mandat introuvable" description={`Aucun mandat ne porte l'identifiant « ${id} ».`} backHref={agenceRoutes.mandats} backLabel="Retour aux mandats" />;
  }
  return <Overview index={index} id={id} />;
}

function Overview({ index, id }: { index: Portefeuille; id: string }) {
  const overview = useMandateOverview(id);
  const detail = useMandatDetail(id).data;
  const listed = index.mandat(id);
  if (!listed) return null;
  return (
    <QueryState query={overview} label="Le mandat">
      {(data) => <MandatDetail index={index} overview={data} mandat={detail ? { ...listed, ...detail } : listed} detailed={detail !== undefined} />}
    </QueryState>
  );
}

function MandatDetail({ index, overview, mandat, detailed }: { index: Portefeuille; overview: MandateOverview; mandat: Mandat; detailed: boolean }) {
  const { canWrite } = usePortefeuilleAccess();
  const router = useRouter();
  const [tab, setTab] = useState<TabValue>("resume");
  const [editing, setEditing] = useState(false);
  const [renewing, setRenewing] = useState(false);
  const { download, failure } = useDocumentDownload();
  const { mandant, agency, units, counts, documents, payouts } = overview;
  const access = useOwnerAccessState(mandant.id);

  const todayIso = index.data.todayIso;
  const currency = currencyOfMandat(mandat);
  const state = mandatState(mandat, todayIso);
  const legal = `${mandant.display_name}, ${mandantLegalText(mandant)}`;
  const fee = `${feeText(mandat, false)}${mandat.termsMissing === true ? "" : mandat.feeTaxMode === "incl_tax" ? " TTC" : " HT"}`;
  const feeBase = mandat.flatFeeMinor !== undefined ? "par mois" : mandat.feeBase === "rent_and_charges" ? "des loyers et charges encaissés" : "des loyers encaissés";
  const events = termsEvents(mandat);
  const signedFile = documents.find((item) => item.kind === "signed_mandate" && item.file_id !== null);
  const canTerminate = canWrite && isOperational(state) && state !== "resilie" && state !== "suspendu";
  const accessLabel = access.data ? (access.data.accesses.length > 0 ? "espace propriétaire actif" : "espace propriétaire non activé") : null;
  const startEdit = () => {
    if (mandat.status !== "brouillon") router.push(mandatAvenantHref(mandat.id));
    else setEditing(true);
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Mandats", href: agenceRoutes.mandats }, { label: mandat.number }]}
        title={
          <>
            {`Mandat ${mandat.number}`}
            <PillBadge pill={MANDAT_STATE_PILLS[state]} />
          </>
        }
        subtitle={`${legal} · ${unitCountText(overview.mandate.unit_count)} · du ${formatDay(mandat.startIso)} au ${formatDay(mandat.endIso)}`}
        actions={
          <>
            <StaffWriteButton
              variant="secondary"
              label="Écrire au mandant"
              target={{ kind: "owner", partyId: mandant.id, partyName: mandant.display_name, links: [{ id: mandat.id, label: `Mandat ${mandat.number}` }], defaultLinkId: mandat.id }}
            />
            {canWrite ? (
              <Button variant="secondary" onClick={startEdit}>
                <Icon icon={Pencil} />
                Modifier
              </Button>
            ) : null}
            {signedFile ? (
              <Button variant="secondary" onClick={() => { void download(signedFile); }}>
                <Icon icon={Download} />
                Télécharger le mandat
              </Button>
            ) : null}
            {canWrite && !mandat.archived ? (
              <Button asChild>
                <Link href={mandatAvenantHref(mandat.id)}>
                  <Icon icon={FilePlus} />
                  Ajouter un avenant
                </Link>
              </Button>
            ) : null}
            <MandatMenu
              mandat={mandat}
              state={state}
              todayIso={todayIso}
              label={`Autres actions pour le mandat ${mandat.number}`}
              items={[
                ...(canWrite && state === "a_renouveler" ? [{ id: "renouveler", label: "Renouveler le mandat", onSelect: () => { setRenewing(true); } }] : []),
                ...(canTerminate ? [{ id: "fin", label: "Mettre fin au mandat", href: mandatTerminationHref(mandat.id), tone: "danger" as const }] : []),
                { id: "historique", label: "Voir l'historique", onSelect: () => { setTab("historique"); } },
              ]}
            />
          </>
        }
      />

      {failure ? <Alert tone="danger" title="Téléchargement impossible">{failure}</Alert> : null}
      {mandat.termination ? (
        <Alert tone="warning" title={`Fin de mandat programmée le ${formatDay(mandat.termination.effectIso)}`}>
          {mandat.termination.note || "Le mandat est résilié. Les comptes seront soldés avant la date d'effet."}
        </Alert>
      ) : null}
      {detailed ? <EndRequestNotice mandateId={mandat.id} mandateNumber={mandat.number} /> : null}

      <Tabs value={tab} defaultValue="resume" onValueChange={(next) => { setTab(next as TabValue); }}>
        <TabList aria-label="Sections du mandat">
          <Tab value="resume">Résumé</Tab>
          <Tab value="biens" count={counts.units}>Biens</Tab>
          <Tab value="reversements" count={counts.payouts}>Reversements</Tab>
          <Tab value="documents" count={counts.documents}>Documents</Tab>
          <Tab value="historique" count={counts.history}>Historique</Tab>
        </TabList>

        <TabPanel value="resume" className="flex min-w-0 flex-col gap-3">
          <KpiGrid>
            <KpiCard label="Honoraires" value={fee} detail={mandat.termsMissing === true ? "à compléter" : feeBase} />
            <KpiCard label="Reversement" value={payoutText(mandat)} detail="de chaque mois, par virement" />
            <KpiCard label="Échéance" value={formatDay(mandat.endIso)} detail={relativeMonths(todayIso, mandat.endIso)} />
            <KpiCard label="Loyers gérés" value={`${amountText(overview.mandate.monthly_rent)} par mois`} detail="charges comprises" />
          </KpiGrid>

          <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
            <SectionCard title="Conditions du mandat" {...(canWrite ? { action: <Button variant="link" onClick={startEdit}>Modifier</Button> } : {})}>
              <KeyValueList
                columns={2}
                items={[
                  { label: "Mandataire", value: agency.legal_name ?? index.data.agencyName },
                  { label: "Mandant", value: legal },
                  { label: "Prise d'effet", value: formatDay(mandat.startIso) },
                  { label: "Échéance", value: formatDay(mandat.endIso) },
                  { label: "Reconduction", value: mandat.renewal === "tacite" ? "Tacite reconduction" : "Aucune, à renouveler" },
                  { label: "Type de mandat", value: mandat.typeLabel ?? "—" },
                  { label: "Honoraires", value: mandat.termsMissing === true ? TERMS_MISSING_LABEL : `${fee}, ${feeBase}` },
                  { label: "Reversement", value: mandat.termsMissing === true ? TERMS_MISSING_LABEL : `${payoutText(mandat)}${mandant.iban_last4 === null ? ", aucun IBAN" : `, compte •••• ${mandant.iban_last4}`}` },
                  { label: "Travaux sans accord", value: mandat.termsMissing === true ? TERMS_MISSING_LABEL : `Jusqu'à ${formatEuros(mandat.worksLimitMinor, currency)}` },
                  { label: "Préavis de résiliation", value: mandat.noticeMonths === undefined ? "—" : plural(mandat.noticeMonths, "mois", "mois") },
                  { label: "Signature", value: mandat.signedOnIso ? `Signé le ${formatDay(mandat.signedOnIso)}` : "Non signé" },
                  ...(agency.guarantee_provider === null ? [] : [{ label: "Garantie financière", value: agency.guarantee_provider }]),
                ]}
              />
            </SectionCard>
            <SectionCard title="Mandant" action={<Button variant="link" asChild><Link href={mandantHref(mandant.id)}>Ouvrir</Link></Button>}>
              <div className="flex items-center gap-2">
                <Avatar initials={initialsOf(mandant.display_name)} size="md" />
                <div className="flex min-w-0 flex-col">
                  <strong className="truncate text-body-strong text-fg">{mandant.display_name}</strong>
                  <span className="text-caption text-fg-subtle">{[mandantLegalText(mandant), accessLabel].filter(Boolean).join(" · ")}</span>
                </div>
              </div>
              {mandant.payable && mandant.payable.amount.amount > 0 ? (
                <ListRow
                  title="Reversement à venir"
                  caption={`${amountText(mandant.payable.amount)}${mandant.payable.next_payout_on === null ? "" : ` le ${dayText(mandant.payable.next_payout_on)}`}`}
                  trailing={<Badge tone="info">À reverser</Badge>}
                />
              ) : null}
            </SectionCard>
          </div>

          <SectionCard title="Biens du mandat" action={<Button variant="link" onClick={() => { setTab("biens"); }}>{`Tout voir, ${String(counts.units)}`}</Button>}>
            <LettingsTable lettings={units} label="Biens loués du mandat" />
          </SectionCard>
          <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-2">
            <SectionCard title="Documents" action={<Button variant="link" onClick={() => { setTab("documents"); }}>{`Tout voir, ${String(counts.documents)}`}</Button>}>
              <ReportingDocumentList documents={documents} limit={2} />
            </SectionCard>
            <SectionCard title="Historique" action={<Button variant="link" onClick={() => { setTab("historique"); }}>{`Tout voir, ${String(counts.history)}`}</Button>}>
              <HistoryList overview={overview} limit={3} />
            </SectionCard>
          </div>
        </TabPanel>

        <TabPanel value="biens">
          <SectionCard title="Biens du mandat">
            <MandatUnitsPanel mandat={mandat} state={state} />
          </SectionCard>
        </TabPanel>
        <TabPanel value="reversements">
          <SectionCard title="Reversements au mandant">
            <PayoutList payouts={payouts} />
          </SectionCard>
        </TabPanel>
        <TabPanel value="documents" className="flex min-w-0 flex-col gap-3">
          <SectionCard title="Documents">
            <ReportingDocumentList documents={documents} />
          </SectionCard>
          <SectionCard title="Partage avec le mandant">
            <MandatDocumentsPanel mandat={mandat} canWrite={canWrite} />
          </SectionCard>
        </TabPanel>
        <TabPanel value="historique" className="flex min-w-0 flex-col gap-3">
          <SectionCard title="Historique">
            <HistoryList overview={overview} />
          </SectionCard>
          <SectionCard title="Conditions successives">
            <EventList events={events} />
          </SectionCard>
        </TabPanel>
      </Tabs>

      {editing && canWrite ? <ConditionsDialog mandat={mandat} api onOpenChange={setEditing} /> : null}
      {renewing ? <RenewMandatDialog mandat={mandat} onOpenChange={setRenewing} /> : null}
    </>
  );
}
