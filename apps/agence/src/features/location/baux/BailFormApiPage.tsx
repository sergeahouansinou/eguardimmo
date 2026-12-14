"use client";

import {
  LEASE_PAYMENT_METHODS,
  PlanLimitAlert,
  acceptsAmountEntry,
  bauxPaths,
  entryRefusal,
  errorMessage,
  isPlanLimitError,
  leaseInputSchema,
  leasePaymentMethodLabel,
  noticeAfterNavigation,
  progressLabel,
  requiredProgress,
  tenantNameOf,
  unitFullLabel,
  useCreateLease,
  useGestionNavigation,
  useLeases,
  useNotify,
  useTenants,
  useUnits,
  useUpdateLease,
  useZodForm,
} from "@eguardimmo/gestion";
import type { Lease, LeaseInput } from "@eguardimmo/gestion";
import { Alert, Button, Icon, PageHeader, RadioGroup, Select, Skeleton, Textarea, TextField } from "@eguardimmo/ui";
import { Check } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { z } from "zod";
import { SectionCard } from "@/components/ui/SectionCard";
import { localToday } from "@/features/portefeuille/api/listState";
import { agenceRoutes } from "@/espace/routes";
import { addDays, addMonths, formatDay } from "@/lib/dates";
import { useRefreshLocation, useUnitContext } from "../api/queries";
import { MandateFees, Recap, typedMinor } from "./form/FormAside";
import { DUE_DAYS, DURATIONS, LEASE_TYPES, conditionsOf, emptyValues, valuesOf } from "./form/leaseValues";
import { TenantsField } from "./form/TenantsField";

const isoDate = z.iso.date();

export function BailFormApiPage({ id }: { id?: string }) {
  const { search } = useGestionNavigation();
  if (id === undefined) {
    const requested = search.get("debut") ?? "";
    return <LeaseForm initial={emptyValues(search.get("bien") ?? "", search.get("locataire") ?? "", isoDate.safeParse(requested).success ? requested : "")} />;
  }
  return <LeaseEdit id={id} />;
}

function Stopped({ title, reason, backHref, backLabel }: { title: string; reason: string; backHref: string; backLabel: string }) {
  return (
    <>
      <PageHeader Link={Link} breadcrumb={[{ label: "Baux", href: agenceRoutes.baux }, { label: "Modifier" }]} title={title} />
      <Alert tone="info" title={reason}>
        <div className="mt-1">
          <Button asChild variant="secondary" size="sm">
            <Link href={backHref}>{backLabel}</Link>
          </Button>
        </div>
      </Alert>
    </>
  );
}

function LeaseEdit({ id }: { id: string }) {
  const leases = useLeases();
  if (leases.isError) return <Stopped title="Modifier le bail" reason="Le bail n’a pas pu être chargé" backHref={agenceRoutes.baux} backLabel="Retour aux baux" />;
  if (!leases.data) {
    return (
      <div role="status" aria-label="Chargement du bail">
        <Skeleton shape="block" className="h-48" />
      </div>
    );
  }
  const lease = leases.data.find((entry) => entry.id === id);
  if (!lease) return <Stopped title="Bail introuvable" reason="Ce bail n’existe pas" backHref={agenceRoutes.baux} backLabel="Retour aux baux" />;
  const back = bauxPaths.detail(lease.id);
  if (lease.unsupported !== undefined) return <Stopped title={lease.reference} reason={lease.unsupported} backHref={back} backLabel="Retour au bail" />;
  if (lease.status === "termine") return <Stopped title="Bail terminé" reason="Un bail terminé ne peut plus être modifié." backHref={back} backLabel="Retour au bail" />;
  if (!acceptsAmountEntry(lease)) return <Stopped title="Modification indisponible" reason={entryRefusal(lease.currency)} backHref={back} backLabel="Retour au bail" />;
  return <LeaseForm lease={lease} initial={valuesOf(lease)} />;
}

function TocLink({ href, label, done }: { href: string; label: string; done: boolean }) {
  return (
    <a href={href} className="inline-flex min-h-9 items-center gap-1.5 rounded-sm px-2 text-body text-fg-muted hover:bg-muted">
      {done ? <Icon icon={Check} /> : null}
      {label}
      {done ? <span className="sr-only">, renseigné</span> : null}
    </a>
  );
}

function LeaseForm({ lease, initial }: { lease?: Lease; initial: LeaseInput }) {
  const { push, Link: NavigationLink } = useGestionNavigation();
  const notify = useNotify();
  const refresh = useRefreshLocation();
  const [planError, setPlanError] = useState<unknown>(null);
  const units = useUnits();
  const tenants = useTenants();
  const leases = useLeases();
  const create = useCreateLease();
  const update = useUpdateLease(lease?.id ?? "");
  const form = useZodForm(leaseInputSchema, initial);
  const context = useUnitContext(form.values.unitId);
  const editing = lease !== undefined;
  const pending = create.isPending || update.isPending;

  const unitList = units.data ?? [];
  const tenantList = (tenants.data ?? []).filter((tenant) => tenant.status !== "archive");
  const unit = unitList.find((entry) => entry.id === form.values.unitId);
  const tenantNames = form.values.tenantIds.map((tenantId) => {
    const tenant = tenantList.find((entry) => entry.id === tenantId);
    return tenant ? tenantNameOf(tenant) : tenantId;
  });

  const sameUnit = (leases.data ?? []).filter((other) => other.id !== lease?.id && other.unitId === form.values.unitId && (other.status === "en_cours" || other.status === "preavis" || other.status === "a_venir"));
  const start = form.values.start;
  const durationMonths = Number(form.values.durationMonths);
  const startsOn = isoDate.safeParse(start).success ? start : null;
  const end = startsOn !== null && durationMonths > 0 ? addDays(addMonths(startsOn, durationMonths), -1) : null;
  const lastEnd = sameUnit.reduce<string | null>((latest, other) => (latest === null || other.end > latest ? other.end : latest), null);
  const conflict = end ? sameUnit.find((other) => other.end >= start && other.start <= end) : undefined;
  const progress = requiredProgress(form.values);

  const leaving = context.data?.lease;
  const relocation =
    !editing && unit && leaving?.departure_on && context.data ? `Relocation de ${unit.label} après le départ de ${context.data.tenants.map((tenant) => tenant.display_name).join(", ")}.` : null;
  const mandate = context.data?.mandate ?? null;
  const subtitle = [relocation ?? "Le bien, les locataires et les conditions. Vous pouvez enregistrer un brouillon à tout moment.", mandate === null ? null : `Le bail est rattaché au mandat ${mandate.reference}.`]
    .filter((part) => part !== null)
    .join(" ");

  const save = async (asDraft: boolean) => {
    form.setValue("asDraft", asDraft);
    const values = leaseInputSchema.safeParse({ ...form.values, asDraft });
    if (!values.success) {
      form.submit();
      return;
    }
    setPlanError(null);
    try {
      const saved = lease ? await update.mutateAsync(values.data) : await create.mutateAsync(values.data);
      noticeAfterNavigation({ title: asDraft ? "Brouillon enregistré" : editing ? "Bail modifié" : "Bail créé", description: saved.reference });
      void refresh();
      push(bauxPaths.detail(saved.id));
    } catch (error) {
      if (isPlanLimitError(error)) setPlanError(error);
      else notify({ tone: "danger", title: "Enregistrement impossible", description: errorMessage(error) });
    }
  };

  const bind = (name: "start" | "rent" | "charges" | "deposit") => ({
    value: form.values[name],
    error: form.error(name),
    onChange: (event: { target: { value: string } }) => { form.setValue(name, event.target.value); },
    onBlur: () => { form.touch(name); },
  });

  const toggleTenant = (tenantId: string) => {
    const current = form.values.tenantIds;
    form.setValue("tenantIds", current.includes(tenantId) ? current.filter((entry) => entry !== tenantId) : [...current, tenantId]);
    form.touch("tenantIds");
  };

  const duplicateFrom = (leaseId: string) => {
    const source = (leases.data ?? []).find((entry) => entry.id === leaseId);
    if (!source) return;
    const values = conditionsOf(source);
    form.setValue("furnished", values.furnished);
    form.setValue("durationMonths", values.durationMonths);
    form.setValue("paymentMethod", values.paymentMethod);
    form.setValue("note", values.note);
    form.setValue("rent", values.rent);
    form.setValue("charges", values.charges);
    form.setValue("deposit", values.deposit);
    form.setValue("dueDay", values.dueDay);
    notify({ title: "Conditions reprises", description: `Celles du bail ${source.reference}. Vérifiez-les avant d’enregistrer.` });
  };

  return (
    <form noValidate className="flex min-w-0 flex-col gap-3.5" onSubmit={(event) => { event.preventDefault(); void save(false); }}>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Baux", href: agenceRoutes.baux }, ...(lease ? [{ label: lease.reference, href: bauxPaths.detail(lease.id) }] : []), { label: editing ? "Modifier" : "Nouveau bail" }]}
        title={editing ? `Modifier le bail ${lease.reference}` : "Nouveau bail"}
        subtitle={subtitle}
      />
      <PlanLimitAlert error={planError} Link={NavigationLink} />
      {units.isError || tenants.isError ? <Alert tone="danger" title="Les données du formulaire n’ont pas pu être chargées">Rechargez la page. Si le problème persiste, contactez le support.</Alert> : null}
      {unit && lastEnd ? (
        <Alert tone="info" title={`${unit.label} est occupé jusqu’au ${formatDay(lastEnd)}`}>
          Le nouveau bail ne peut commencer qu’après l’état des lieux de sortie.
        </Alert>
      ) : null}

      <nav aria-label="Aller à" className="flex flex-wrap items-center gap-1">
        <span className="text-caption text-fg-subtle">Aller à</span>
        <TocLink href="#bien" label="Bien et locataire" done={form.values.unitId !== "" && form.values.tenantIds.length > 0} />
        <TocLink href="#conditions" label="Conditions" done={startsOn !== null && typedMinor(form.values.rent) > 0 && form.values.charges !== "" && form.values.deposit !== ""} />
        <TocLink href="#paiement" label="Paiement" done />
        <TocLink href="#recap" label="Récapitulatif" done={false} />
        {mandate === null ? null : <TocLink href="#honoraires" label="Honoraires du mandat" done={false} />}
      </nav>

      {!editing && (leases.data?.length ?? 0) > 0 ? (
        <div role="group" aria-label="Remplir plus vite" className="flex flex-wrap items-end gap-2">
          <Select
            label="Remplir plus vite"
            placeholder="Dupliquer un bail"
            searchable
            searchPlaceholder="Rechercher un bail"
            value=""
            onValueChange={duplicateFrom}
            options={(leases.data ?? []).filter((entry) => entry.unsupported === undefined && acceptsAmountEntry(entry)).map((entry) => ({ value: entry.id, label: entry.reference }))}
            className="w-64 max-w-full"
          />
        </div>
      ) : null}

      <div className="grid grid-cols-1 items-start gap-3.5 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <div className="flex min-w-0 flex-col gap-3.5">
          <div id="bien">
            <SectionCard title="Bien et locataire">
              <Select
                label="Lot *"
                placeholder="Choisir un lot, ex. : Apt 6"
                searchable
                value={form.values.unitId}
                error={form.error("unitId")}
                onValueChange={(value) => { form.setValue("unitId", value); form.touch("unitId"); }}
                options={unitList.map((entry) => ({ value: entry.id, label: `${unitFullLabel(entry)}${entry.vacant ? " (libre)" : ""}` }))}
              />
              <TenantsField tenants={tenantList} selected={form.values.tenantIds} onToggle={toggleTenant} error={form.error("tenantIds")} />
              {sameUnit.length > 0 ? <p className="text-caption text-fg-subtle">{`Baux sur ce bien : ${sameUnit.map((other) => other.reference).join(", ")}.`}</p> : null}
            </SectionCard>
          </div>
          <div id="conditions">
            <SectionCard title="Conditions">
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <TextField label="Date de début *" type="date" placeholder="jj/mm/aaaa" {...bind("start")} />
                <Select
                  label="Type de bail *"
                  placeholder="Choisir un type de bail"
                  value={form.values.furnished ? "meuble" : "vide"}
                  onValueChange={(value) => { form.setValue("furnished", value === "meuble"); form.setValue("durationMonths", value === "meuble" ? "12" : "36"); }}
                  options={LEASE_TYPES}
                />
                <Select
                  label="Durée *"
                  placeholder="Choisir une durée"
                  value={form.values.durationMonths}
                  error={form.error("durationMonths")}
                  onValueChange={(value) => { form.setValue("durationMonths", value); }}
                  options={DURATIONS}
                />
                <Select
                  label="Jour d’échéance *"
                  placeholder="Choisir un jour"
                  value={form.values.dueDay}
                  error={form.error("dueDay")}
                  onValueChange={(value) => { form.setValue("dueDay", value); }}
                  options={DUE_DAYS}
                />
              </div>
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
                <TextField label="Loyer hors charges, € *" inputMode="decimal" placeholder="Ex. 850" {...bind("rent")} />
                <TextField label="Provisions pour charges, € *" inputMode="decimal" placeholder="Ex. 80" {...bind("charges")} />
                <TextField label="Dépôt de garantie, € *" inputMode="decimal" placeholder="Ex. 850" hint={form.values.furnished ? "Maximum 2 mois de loyer" : "Maximum 1 mois de loyer"} {...bind("deposit")} />
              </div>
              {conflict ? (
                <Alert tone="warning" title={`Ce bien est déjà couvert par le bail ${conflict.reference} sur cette période.`}>
                  La création sera refusée si le bail existant est en cours. Ajustez les dates ou résiliez-le d’abord.
                </Alert>
              ) : null}
            </SectionCard>
          </div>
          <div id="paiement">
            <SectionCard title="Paiement">
              <RadioGroup
                label="Mode de paiement"
                value={form.values.paymentMethod}
                onValueChange={(value) => { form.setValue("paymentMethod", LEASE_PAYMENT_METHODS.find((method) => method === value) ?? "virement"); }}
                options={LEASE_PAYMENT_METHODS.map((method) => ({ value: method, label: leasePaymentMethodLabel[method] }))}
              />
              <Textarea label="Note interne" placeholder="Ex. Garant à rencontrer avant la signature" value={form.values.note} onChange={(event) => { form.setValue("note", event.target.value); }} />
              <p className="text-caption text-fg-subtle">Le locataire est ajouté à l’échéancier dès la création. Les avis d’échéance sont préparés le mois précédent.</p>
            </SectionCard>
          </div>
        </div>
        <aside className="flex min-w-0 flex-col gap-3.5">
          <Recap
            unitLabel={unit ? unit.label : "—"}
            tenantNames={tenantNames}
            start={startsOn === null ? "—" : formatDay(startsOn)}
            end={startsOn !== null && end !== null ? `${formatDay(startsOn)} au ${formatDay(end)}` : "—"}
            rent={form.values.rent}
            charges={form.values.charges}
            deposit={form.values.deposit}
            status={startsOn !== null && startsOn > localToday() ? "À venir" : "En cours"}
          />
          <MandateFees context={context.data} />
        </aside>
      </div>

      <div className="sticky bottom-0 z-10 flex flex-wrap items-center justify-between gap-2 border-t border-line bg-page py-2">
        <p className="text-caption text-fg-muted">{progressLabel(progress)}</p>
        <div className="flex flex-wrap justify-end gap-2">
          <Button type="button" variant="ghost" onClick={() => { push(lease ? bauxPaths.detail(lease.id) : bauxPaths.list); }}>Annuler</Button>
          {lease && lease.status !== "brouillon" ? null : (
            <Button type="button" variant="secondary" loading={pending} onClick={() => { void save(true); }}>Enregistrer le brouillon</Button>
          )}
          <Button type="submit" loading={pending}>{editing ? "Enregistrer le bail" : "Créer le bail"}</Button>
        </div>
      </div>
    </form>
  );
}
