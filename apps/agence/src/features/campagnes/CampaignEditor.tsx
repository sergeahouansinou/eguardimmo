"use client";

import {
  AttachmentsPanel,
  BODY_MAX,
  CampaignTestFeedback,
  CampaignsGuard,
  MERGE_FIELDS,
  NO_PROSPECTING_TEXT,
  PLAIN_TEXT_NOTICE,
  Preview,
  SUBJECT_MAX,
  formatDateTime,
  isEditable,
  localValueToIso,
  mergeToken,
  reachLabel,
  reachOf,
  scheduleIssue,
  toDateTimeLocalValue,
  useAudiences,
  useApiCampaign,
  useCampaignsConfig,
  useFinalize,
  useSendTest,
  validateEditor,
} from "@eguardimmo/messagerie";
import type { ApiCampaign, AudienceOption, BuildingScope, CampaignAudienceKind, CampaignTestFeedbackState, EditorValues } from "@eguardimmo/messagerie";
import { Alert, Button, Card, ConfirmDialog, Icon, PageHeader, Skeleton, Switch, TextField, Textarea } from "@eguardimmo/ui";
import { CalendarClock, MailCheck, Save, Send } from "lucide-react";
import { useRef, useState } from "react";
import { FactBar } from "@/components/ui/FactBar";
import { SectionCard } from "@/components/ui/SectionCard";
import { RadioCards } from "@/features/kit/OptionCards";
import { FormStepper, StepAnchor } from "@/features/portefeuille/shared/FormStepper";
import { EditorAudienceCard, recipientWords } from "./EditorAudienceCard";

const EDITOR_SUBTITLE = "Un e-mail envoyé à plusieurs personnes. Chacune le reçoit à part, avec son prénom.";

type Errors = Partial<Record<"subject" | "body" | "buildingIds" | "scheduledAt", string>>;
type Timing = "now" | "later";

function LiveAttachments({ campaign }: { campaign: ApiCampaign }) {
  const live = useApiCampaign(campaign.id);
  return <AttachmentsPanel campaignId={campaign.id} attachments={live.data?.attachments ?? campaign.attachments} editable />;
}

function Fact({ term, value }: { term: string; value: string }) {
  return (
    <>
      <dt className="text-fg-subtle">{term}</dt>
      <dd className="min-w-0 text-fg tabular-nums [overflow-wrap:anywhere]">{value}</dd>
    </>
  );
}

function EditorForm({ existing, audiences, onReload }: { existing: ApiCampaign | null; audiences: readonly AudienceOption[]; onReload: () => void }) {
  const { capabilities, routes, now, senderName, Link } = useCampaignsConfig();
  const options = audiences.filter((option) => capabilities.audiences.includes(option.audience));
  const [current, setCurrent] = useState(existing);
  const [subject, setSubject] = useState(existing?.subject ?? "");
  const [body, setBody] = useState(existing?.body ?? "");
  const [audience, setAudience] = useState<CampaignAudienceKind>(existing?.audience ?? options[0]?.audience ?? "tenants");
  const [buildingIds, setBuildingIds] = useState<string[]>(existing?.buildingIds ?? []);
  const [scope, setScope] = useState<BuildingScope>((existing?.buildingIds.length ?? 0) > 0 ? "some" : "all");
  const [copyToHistory, setCopyToHistory] = useState(existing?.copyToHistory ?? true);
  const [timing, setTiming] = useState<Timing>("now");
  const [when, setWhen] = useState("");
  const [errors, setErrors] = useState<Errors>({});
  const [notice, setNotice] = useState<string | null>(null);
  const [confirming, setConfirming] = useState(false);
  const bodyRef = useRef<HTMLTextAreaElement>(null);
  const test = useSendTest();

  const values: EditorValues = { subject, body, audience, buildingIds, copyToHistory, scope };
  const flow = useFinalize({
    current,
    setCurrent,
    draft: () => ({ subject: subject.trim(), body, audience, buildingIds: audience === "tenants" ? buildingIds : [], copyToHistory }),
  });
  const selected = options.find((option) => option.audience === audience);
  const reach = selected ? reachOf(selected, audience === "tenants" ? buildingIds : []) : null;
  const reachWords = reach ? `${reach.exact ? "" : "jusqu’à "}${recipientWords(audience, reach.count)}` : "";
  const locked = flow.busy || flow.saving;
  const scheduledAt = timing === "later" && when !== "" ? localValueToIso(when) : null;
  const whenText = timing === "now" ? "Tout de suite" : scheduledAt === null ? "À choisir" : formatDateTime(scheduledAt);
  const attachmentCount = current?.attachments.length ?? 0;
  const testFeedback: CampaignTestFeedbackState = test.isSuccess
    ? { kind: "success", to: test.data.sentTo }
    : test.isError
      ? { kind: "error", message: test.error.message }
      : null;

  const clear = (key: keyof Errors) => {
    if (errors[key]) setErrors((previous) => ({ ...previous, [key]: undefined }));
  };

  const check = (strict: boolean, scheduling: boolean): boolean => {
    const found = validateEditor(values, strict);
    const next: Errors = {};
    for (const key of ["subject", "body", "buildingIds"] as const) {
      const message = found[key];
      if (message !== undefined) next[key] = message;
    }
    if (scheduling) {
      const issue = scheduledAt === null ? "Choisissez la date et l’heure d’envoi" : scheduleIssue(scheduledAt, now());
      if (issue !== null) next.scheduledAt = issue;
    }
    setErrors(next);
    return Object.keys(next).length === 0;
  };

  const insertField = (field: string) => {
    const target = bodyRef.current;
    const token = mergeToken(field);
    const start = target?.selectionStart ?? body.length;
    const end = target?.selectionEnd ?? body.length;
    setBody(`${body.slice(0, start)}${token}${body.slice(end)}`);
    clear("body");
    requestAnimationFrame(() => {
      target?.focus();
      target?.setSelectionRange(start + token.length, start + token.length);
    });
  };

  const saveDraft = async () => {
    setNotice(null);
    if (!check(false, false)) return;
    const saved = await flow.save();
    if (saved) setNotice(saved.lockVersion === 1 ? "Brouillon enregistré. Vous pouvez maintenant ajouter des pièces jointes." : "Brouillon enregistré.");
  };

  const requestTest = () => {
    setNotice(null);
    if (!check(true, false)) return;
    test.mutate({ subject: subject.trim(), body, audience });
  };

  const start = () => {
    setNotice(null);
    if (check(true, timing === "later")) setConfirming(true);
  };

  const confirm = () => {
    const action = scheduledAt === null ? { kind: "send" as const } : { kind: "schedule" as const, scheduledAt };
    void flow.finalize(action, () => { setConfirming(false); }).then(() => { setConfirming(false); });
  };

  const filled = [subject.trim() !== "", body.trim() !== ""].filter(Boolean).length;
  const count = reach ? recipientWords(audience, reach.count) : "";
  const primary = timing === "now" ? `Envoyer à ${count}` : `Programmer pour ${count}`;

  return (
    <form
      noValidate
      aria-label={current ? "Modifier la campagne" : "Nouvelle campagne"}
      className="flex min-w-0 flex-col gap-3.5"
      onSubmit={(event) => {
        event.preventDefault();
      }}
    >
      <FormStepper
        steps={[
          { id: "destinataires", label: "Destinataires", done: (reach?.count ?? 0) > 0 && (scope === "all" || buildingIds.length > 0) },
          { id: "message", label: "Message", done: filled === 2 },
          { id: "envoi", label: "Envoi", done: timing === "now" || scheduledAt !== null },
          { id: "pieces", label: "Pièces jointes", done: attachmentCount > 0 },
          { id: "recapitulatif", label: "Récapitulatif" },
        ]}
      />
      <div className="grid min-w-0 items-start gap-3.5 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <div className="flex min-w-0 flex-col gap-3.5">
          <StepAnchor id="destinataires">
            <EditorAudienceCard
              options={options}
              audience={audience}
              scope={scope}
              buildingIds={buildingIds}
              disabled={locked}
              error={errors.buildingIds}
              onChange={(nextAudience, nextScope) => {
                setAudience(nextAudience);
                setScope(nextScope);
                if (nextScope === "all") setBuildingIds([]);
                clear("buildingIds");
              }}
              onBuildingsChange={(ids) => { setBuildingIds(ids); clear("buildingIds"); }}
            />
          </StepAnchor>
          <StepAnchor id="message">
            <SectionCard title="Message">
              <div className="flex flex-col gap-3">
                <div className="flex min-w-0 flex-col gap-0.5">
                  <span className="text-caption text-fg-muted">Expéditeur</span>
                  <span className="text-body font-medium text-fg">{senderName ?? "Votre organisation"}</span>
                  <span className="text-caption text-fg-subtle">{`${NO_PROSPECTING_TEXT} ${PLAIN_TEXT_NOTICE}`}</span>
                </div>
                <TextField
                  label="Objet *"
                  placeholder="Ex. Coupure d’eau lundi 16 novembre"
                  value={subject}
                  maxLength={SUBJECT_MAX}
                  disabled={locked}
                  onChange={(event) => { setSubject(event.target.value); clear("subject"); }}
                  {...(errors.subject ? { error: errors.subject } : {})}
                />
                <div role="group" aria-label="Champs de fusion" className="flex flex-wrap items-center gap-1.5">
                  <span className="text-caption text-fg-subtle">Insérer :</span>
                  {MERGE_FIELDS[audience].map((field) => (
                    <Button key={field} variant="secondary" size="sm" disabled={locked} onClick={() => { insertField(field); }}>
                      {field}
                    </Button>
                  ))}
                </div>
                <Textarea
                  ref={bodyRef}
                  label="Contenu *"
                  placeholder="Ex. Bonjour {{ Prénom }}, une coupure d’eau est prévue lundi de 9 h à 12 h."
                  hint={`${String(body.length)} / ${String(BODY_MAX).replace(/\B(?=(\d{3})+$)/g, " ")} caractères`}
                  rows={8}
                  value={body}
                  disabled={locked}
                  onChange={(event) => { setBody(event.target.value); clear("body"); }}
                  {...(errors.body ? { error: errors.body } : {})}
                />
                <Preview subject={subject} body={body} audience={audience} senderName={senderName} />
              </div>
            </SectionCard>
          </StepAnchor>
        </div>
        <div className="flex min-w-0 flex-col gap-3.5">
          <StepAnchor id="envoi">
            <SectionCard title="Envoi">
              <RadioCards
                legend="Moment de l’envoi"
                hideLegend
                options={[
                  { value: "now", label: "Tout de suite", disabled: locked },
                  { value: "later", label: "Programmer", disabled: locked },
                ]}
                value={timing}
                onValueChange={(value) => { setTiming(value === "later" ? "later" : "now"); clear("scheduledAt"); }}
              />
              {timing === "later" ? (
                <TextField
                  label="Date et heure"
                  type="datetime-local"
                  placeholder="jj/mm/aaaa hh:mm"
                  hint="Heure de Paris, 15 minutes au moins à partir de maintenant."
                  value={when}
                  min={toDateTimeLocalValue(now().toISOString())}
                  disabled={locked}
                  onChange={(event) => { setWhen(event.target.value); clear("scheduledAt"); }}
                  {...(errors.scheduledAt ? { error: errors.scheduledAt } : {})}
                />
              ) : null}
              <Switch label="Copie dans l’espace des destinataires qui ont un compte" checked={copyToHistory} disabled={locked} onCheckedChange={setCopyToHistory} />
            </SectionCard>
          </StepAnchor>
          <StepAnchor id="pieces">
            <Card>
              {current ? (
                <LiveAttachments campaign={current} />
              ) : (
                <section aria-label="Pièces jointes" className="flex flex-col gap-2">
                  <h2 className="text-block-title text-fg">Pièces jointes</h2>
                  <p className="text-caption text-fg-subtle">Enregistrez le brouillon pour ajouter des pièces jointes (PDF, 5 Mo au plus, 3 pièces).</p>
                </section>
              )}
            </Card>
          </StepAnchor>
          <StepAnchor id="recapitulatif">
            <SectionCard title="Récapitulatif">
              <dl className="grid grid-cols-[6.25rem_minmax(0,1fr)] gap-x-3 gap-y-1.5 text-body">
                <Fact term="Canal" value="E-mail" />
                <Fact term="Destinataires" value={reachWords || "—"} />
                <Fact term="Envoi" value={whenText} />
              </dl>
              <Button variant="secondary" loading={test.isPending} disabled={locked} onClick={requestTest} className="self-start">
                <Icon icon={MailCheck} />
                Recevoir un test
              </Button>
              <CampaignTestFeedback state={testFeedback} />
            </SectionCard>
          </StepAnchor>
        </div>
      </div>
      {notice ? <Alert tone="success" title={notice} /> : null}
      {flow.failure ? (
        <Alert tone="danger" title="Action impossible">
          {flow.failure.message}
          {flow.failure.kind === "versionConflict" ? (
            <Button variant="secondary" size="sm" className="mt-2" onClick={onReload}>
              Recharger la dernière version
            </Button>
          ) : null}
        </Alert>
      ) : null}
      <FactBar filled={filled} total={2} {...(current ? { status: `Brouillon enregistré le ${formatDateTime(current.updatedAt)}` } : {})}>
        <Button variant="ghost" asChild>
          <Link href={routes.list}>Annuler</Link>
        </Button>
        <Button variant="secondary" loading={flow.saving} disabled={flow.busy} onClick={() => { void saveDraft(); }}>
          <Icon icon={Save} />
          Enregistrer le brouillon
        </Button>
        <Button loading={flow.busy} disabled={flow.saving} onClick={start}>
          <Icon icon={timing === "now" ? Send : CalendarClock} />
          {primary}
        </Button>
      </FactBar>
      <ConfirmDialog
        open={confirming}
        onOpenChange={setConfirming}
        title={timing === "now" ? "Envoyer cette campagne ?" : "Programmer cette campagne ?"}
        description={
          timing === "now"
            ? `${selected?.label ?? "Les destinataires"} : ${reach ? reachLabel(reach) : "destinataires"}. L’envoi est définitif et exige une double authentification récente.`
            : `${selected?.label ?? "Les destinataires"} : ${reach ? reachLabel(reach) : "destinataires"}. Envoi le ${whenText}, heure de Paris. Une campagne programmée peut être annulée tant qu’elle n’est pas partie. Une double authentification récente est exigée.`
        }
        confirmLabel={timing === "now" ? "Envoyer maintenant" : "Programmer"}
        loading={flow.busy}
        onConfirm={confirm}
      />
      {flow.proofDialog}
    </form>
  );
}

function EditorBody({ campaignId }: { campaignId: string | null }) {
  const { routes, Link } = useCampaignsConfig();
  const audiences = useAudiences();
  const campaign = useApiCampaign(campaignId);
  const [generation, setGeneration] = useState(0);
  const title = campaignId === null ? "Nouvelle campagne" : "Modifier la campagne";

  const failed = audiences.isError ? audiences.error : campaign.isError ? campaign.error : null;
  let content;
  if (audiences.data === undefined || (campaignId !== null && campaign.data === undefined)) {
    content =
      failed !== null ? (
        <Alert tone="danger" title={failed.message}>
          <Button
            variant="secondary"
            size="sm"
            className="mt-2"
            onClick={() => {
              void audiences.refetch();
              if (campaignId !== null) void campaign.refetch();
            }}
          >
            Réessayer
          </Button>
        </Alert>
      ) : (
        <div role="status" aria-label="Chargement de la campagne" className="flex flex-col gap-2">
          <Skeleton shape="block" className="h-24" />
          <Skeleton shape="block" className="h-40" />
        </div>
      );
  } else if (campaign.data && !isEditable(campaign.data)) {
    content = (
      <Alert tone="warning" title="Cette campagne n’est plus modifiable">
        Seul un brouillon se modifie : une campagne programmée s’annule, une campagne envoyée ne change plus.
        <Button asChild variant="secondary" size="sm" className="mt-2">
          <Link href={routes.detail(campaign.data.id)}>Voir la campagne</Link>
        </Button>
      </Alert>
    );
  } else {
    content = (
      <EditorForm
        key={generation}
        existing={campaignId === null ? null : (campaign.data ?? null)}
        audiences={audiences.data}
        onReload={() => { void campaign.refetch().then(() => { setGeneration((value) => value + 1); }); }}
      />
    );
  }

  return (
    <>
      <PageHeader Link={Link} breadcrumb={[{ label: "Campagnes", href: routes.list }, { label: title }]} title={title} subtitle={EDITOR_SUBTITLE} />
      {content}
    </>
  );
}

export function AgencyCampaignEditor({ campaignId }: { campaignId: string | null }) {
  return (
    <CampaignsGuard>
      <EditorBody campaignId={campaignId} />
    </CampaignsGuard>
  );
}
