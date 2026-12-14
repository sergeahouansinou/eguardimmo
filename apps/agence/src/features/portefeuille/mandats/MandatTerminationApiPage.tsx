"use client";

import { zodResolver } from "@hookform/resolvers/zod";
import { Alert, Button, Card, CardTitle, ConfirmDialog, PageHeader, Select, Textarea, TextField, useToast } from "@eguardimmo/ui";
import { Square } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useMemo, useState } from "react";
import { Controller, useForm, useWatch } from "react-hook-form";
import { FormSection } from "@/components/ui/FormSection";
import { KeyValueList } from "@/components/ui/KeyValueList";
import { NotFoundState } from "@/components/ui/NotFoundState";
import { QueryState } from "@/components/ui/QueryState";
import { agenceRoutes, mandatHref } from "@/espace/routes";
import { formatDay, isoDayOrNull, monthName, parseDay } from "@/lib/dates";
import { amountText, mandantLegalText, tenantsText, unitCountText } from "../api/reportingFormat";
import { useMandateOverview, useTerminationPreview } from "../api/reportingQueries";
import type { TerminationPreview } from "../api/reportingSchemas";
import { TERMINATION_NOTICE_MONTHS, TERMINATION_REASONS, makeTerminationFormSchema } from "../forms";
import type { TerminationFormValues } from "../forms";
import { useMandatDetail, usePortefeuille, usePortefeuilleAccess, useTerminateMandat } from "../queries";
import type { Mandat } from "../schemas";
import { isOperational, mandatState } from "../selectors";
import type { Portefeuille } from "../selectors";
import { FormStepper, StepAnchor } from "../shared/FormStepper";
import type { FormStep } from "../shared/FormStepper";
import { MutationFailure } from "../shared/MutationFailure";
import { RequiredFieldsCount } from "../shared/RequiredFieldsCount";
import { WriteForbidden } from "../shared/WriteForbidden";
import { TERMINATION_TODO, terminationReasonLabel } from "./termination";

export function MandatTerminationApiPage({ id }: { id: string }) {
  const query = usePortefeuille();
  const { canWrite } = usePortefeuilleAccess();
  if (!canWrite) return <WriteForbidden title="Fin de mandat" backHref={mandatHref(id)} backLabel="Retour au mandat" />;
  return (
    <QueryState query={query} label="La fin de mandat">
      {(index) => <Guard index={index} id={id} />}
    </QueryState>
  );
}

function Guard({ index, id }: { index: Portefeuille; id: string }) {
  const detail = useMandatDetail(id);
  const mandat = index.mandat(id);
  if (!mandat) {
    return <NotFoundState title="Mandat introuvable" description={`Aucun mandat ne porte l'identifiant « ${id} ».`} backHref={agenceRoutes.mandats} backLabel="Retour aux mandats" />;
  }
  const state = mandatState(mandat, index.data.todayIso);
  if (!isOperational(state) || state === "resilie") {
    return (
      <NotFoundState
        title={`Mandat ${mandat.number}`}
        description={state === "resilie" ? "La fin de ce mandat est déjà programmée." : "Ce mandat n'est plus en cours : il ne peut pas être résilié."}
        backHref={mandatHref(mandat.id)}
        backLabel="Retour au mandat"
      />
    );
  }
  return (
    <QueryState query={detail} label="La fin de mandat">
      {(data) => <Termination index={index} mandat={{ ...mandat, ...data }} />}
    </QueryState>
  );
}

function pendingSummary(preview: TerminationPreview): { title: string; lines: string[] } | null {
  const overdue = preview.leases.filter((lease) => lease.overdue.amount > 0);
  const lines = overdue.map((lease) => `${lease.units.map((unit) => unit.reference).join(", ")} : ${amountText(lease.overdue)} dus par ${tenantsText(lease.tenants)}.`);
  const payouts = preview.pending_payouts.map((payout) => `Reversement en cours : ${amountText(payout.net)}${payout.execution_on === null ? "" : ` le ${formatDay(payout.execution_on)}`}.`);
  const payable = preview.payable && preview.payable.amount > 0 ? [`À reverser : ${amountText(preview.payable)}.`] : [];
  const hasPayout = payouts.length + payable.length > 0;
  if (lines.length === 0 && !hasPayout) return null;
  const title = lines.length > 0 ? (hasPayout ? "Un impayé et un reversement sont en cours" : "Un impayé est en cours") : "Un reversement est en cours";
  return { title, lines: [...lines, ...payouts, ...payable] };
}

const monthLabel = (iso: string): string => `${monthName(iso).replace(/^./, (letter) => letter.toUpperCase())} ${String(parseDay(iso).year)}`;

function Termination({ index, mandat }: { index: Portefeuille; mandat: Mandat }) {
  const todayIso = index.data.todayIso;
  const noticeMonths = mandat.noticeMonths ?? TERMINATION_NOTICE_MONTHS;
  const router = useRouter();
  const toast = useToast();
  const terminate = useTerminateMandat();
  const overview = useMandateOverview(mandat.id);
  const [pending, setPending] = useState<TerminationFormValues>();
  const [confirming, setConfirming] = useState(false);
  const [failure, setFailure] = useState<{ message: string; error: unknown }>();
  const schema = useMemo(() => makeTerminationFormSchema(todayIso, noticeMonths), [todayIso, noticeMonths]);
  const { register, control, handleSubmit, formState: { errors } } = useForm<TerminationFormValues>({ resolver: zodResolver(schema), defaultValues: { reason: "mandant", effectIso: "", note: "" } });
  const reason = useWatch({ control, name: "reason" });
  const effect = useWatch({ control, name: "effectIso" });
  const effectOn = isoDayOrNull(effect) !== null && effect >= todayIso ? effect : null;
  const previewQuery = useTerminationPreview(mandat.id, effectOn === null ? {} : { effective_on: effectOn }, true);
  const preview = previewQuery.data;
  const summary = preview ? pendingSummary(preview) : null;
  const mandant = index.mandant(mandat.mandantId);
  const subtitleMandant = overview.data ? `${overview.data.mandant.display_name}, ${mandantLegalText(overview.data.mandant)}` : (mandant?.name ?? "Mandant inconnu");

  const required = [TERMINATION_REASONS.some((item) => item.value === reason), effect !== ""];
  const steps: FormStep[] = [
    { id: "fin", label: "Fin du mandat", done: required.every(Boolean) },
    { id: "avant", label: "À faire avant la date d'effet" },
    { id: "consequences", label: "Conséquences" },
  ];
  const unknown = previewQuery.isError ? "Non vérifiable" : "…";

  const submit = handleSubmit((values) => {
    setPending(values);
    setConfirming(true);
  });

  const confirm = () => {
    if (!pending) return;
    setFailure(undefined);
    terminate.mutate(
      { id: mandat.id, termination: { reason: terminationReasonLabel(pending.reason), effectIso: pending.effectIso, noticeIso: todayIso, note: pending.note, amicable: pending.reason === "accord" } },
      {
        onSuccess: () => {
          toast.show({ title: "Fin de mandat enregistrée", description: `Mandat ${mandat.number} résilié au ${formatDay(pending.effectIso)}.` });
          router.push(mandatHref(mandat.id));
        },
        onError: (error) => {
          setConfirming(false);
          setFailure({ message: error.message, error });
        },
      },
    );
  };

  return (
    <>
      <form onSubmit={(event) => { void submit(event); }} noValidate className="flex flex-col gap-3">
        <PageHeader
          Link={Link}
          breadcrumb={[{ label: "Mandats", href: agenceRoutes.mandats }, { label: mandat.number, href: mandatHref(mandat.id) }, { label: "Fin de mandat" }]}
          title={`Mettre fin au mandat ${mandat.number}`}
          subtitle={`${subtitleMandant} · ${unitCountText(overview.data?.mandate.unit_count ?? index.lotCount(mandat))} · échéance initiale le ${formatDay(mandat.endIso)}`}
        />
        {failure ? <MutationFailure title="Résiliation impossible" message={failure.message} error={failure.error} /> : null}
        {previewQuery.isError ? (
          <Alert tone="warning" title="Conséquences non vérifiées">
            Les impayés, dépôts de garantie et reversements en cours n&apos;ont pas pu être relus. Vérifiez-les sur la fiche du mandat avant de confirmer.
          </Alert>
        ) : null}
        {summary ? (
          <Alert tone="warning" title={summary.title}>
            {summary.lines.join(" ")} Ils seront à solder avant la fin du mandat.
          </Alert>
        ) : null}

        <FormStepper steps={steps} />

        <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
          <div className="flex min-w-0 flex-col gap-3">
            <StepAnchor id="fin">
              <FormSection title="Fin du mandat">
                <Controller
                  control={control}
                  name="reason"
                  render={({ field }) => (
                    <Select label="Motif *" placeholder="Choisir un motif" options={TERMINATION_REASONS} value={field.value} onValueChange={field.onChange} {...(errors.reason?.message ? { error: errors.reason.message } : {})} />
                  )}
                />
                <TextField label="Date d'effet *" type="date" placeholder="31/03/2027" {...register("effectIso")} {...(errors.effectIso?.message ? { error: errors.effectIso.message } : {})} />
                <TextField label="Préavis" placeholder="3 mois" value={`${String(noticeMonths)} mois, notifié le ${formatDay(todayIso)}`} readOnly />
                <Textarea label="Observations" placeholder="Ex. : le mandant reprend la gestion directe de ses lots." {...register("note")} {...(errors.note?.message ? { error: errors.note.message } : {})} />
              </FormSection>
            </StepAnchor>
            <StepAnchor id="avant">
              <FormSection title="À faire avant la date d'effet">
                <ul className="flex flex-col gap-1.5">
                  {TERMINATION_TODO.map((item, position) => (
                    <li key={item} className="flex items-center gap-2 text-body text-fg">
                      <Square size={14} aria-hidden="true" className="shrink-0 text-fg-subtle" />
                      {position === 1 && preview ? `${item}, ${amountText(preview.totals.deposits_held)}` : item}
                    </li>
                  ))}
                </ul>
              </FormSection>
            </StepAnchor>
          </div>
          <aside className="flex min-w-0 flex-col gap-3">
            <StepAnchor id="consequences">
              <Card role="group" aria-label="Conséquences">
                <CardTitle as="h2">Conséquences</CardTitle>
                <KeyValueList
                  items={[
                    { label: "Baux concernés", value: preview ? String(preview.totals.lease_count) : unknown },
                    { label: "Dépôts de garantie", value: preview ? amountText(preview.totals.deposits_held) : unknown },
                    { label: "Reversement final", value: preview ? (effectOn === null || preview.final_payout_on === null ? "À la date d'effet" : monthLabel(preview.final_payout_on)) : unknown },
                    { label: "Honoraires dus", value: preview ? (effectOn === null ? "Jusqu'à la date d'effet" : `Jusqu'au ${formatDay(preview.fees_due_until)}`) : unknown },
                  ]}
                />
              </Card>
            </StepAnchor>
          </aside>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-2">
          <RequiredFieldsCount fields={required} />
          <div className="flex flex-wrap justify-end gap-2">
            <Button variant="ghost" asChild>
              <Link href={mandatHref(mandat.id)}>Annuler</Link>
            </Button>
            <Button type="submit" variant="danger">
              Mettre fin au mandat
            </Button>
          </div>
        </div>
      </form>

      <ConfirmDialog
        open={confirming}
        onOpenChange={setConfirming}
        title={`Mettre fin au mandat ${mandat.number} ?`}
        description={`Le mandat prendra fin le ${pending ? formatDay(pending.effectIso) : "—"}. Cette décision est enregistrée dans l'historique.`}
        confirmLabel="Confirmer la fin du mandat"
        tone="danger"
        loading={terminate.isPending}
        onConfirm={confirm}
      />
    </>
  );
}
