"use client";

import {
  AttachmentList,
  AttachmentPicker,
  FormatToolbar,
  NoticeNotAFormalAct,
  fingerprintOf,
  newMessageInputSchema,
  staffKindCopy,
  staffSendFailureMessage,
  useAttachments,
  useSendIntent,
  useStaffConfig,
  useStaffOpenThread,
} from "@eguardimmo/messagerie";
import type { StaffKind } from "@eguardimmo/messagerie";
import { Alert, Button, Icon, PageHeader, Select, TextField, Textarea } from "@eguardimmo/ui";
import { Megaphone, Send, Users } from "lucide-react";
import Link from "next/link";
import { useRef, useState } from "react";
import { FactBar } from "@/components/ui/FactBar";
import { SectionCard } from "@/components/ui/SectionCard";
import { apiMessagerieRoutes } from "@/espace/messagerie";
import { agenceRoutes } from "@/espace/routes";
import { FormStepper, StepAnchor } from "@/features/portefeuille/shared/FormStepper";
import { useMandantMandates, useMandantPeople, useTenantPeople } from "./people";

const NO_LINK = "none";
const SUBTITLE = "Le message est rattaché au mandat ou au bail du destinataire et reste dans son historique.";

type Errors = Partial<Record<"recipientId" | "linkId" | "subject" | "body", string>>;

function parseRecipient(value: string): { kind: StaffKind; partyId: string } | null {
  const [kind, partyId] = value.split(":");
  return (kind === "tenant" || kind === "owner") && partyId ? { kind, partyId } : null;
}

export function AgencyNewMessage() {
  const { routes, navigate, capabilities } = useStaffConfig();
  const withOwners = capabilities.kinds.includes("owner");
  const tenants = useTenantPeople(true);
  const mandants = useMandantPeople(withOwners);
  const [recipient, setRecipient] = useState("");
  const [chosenLink, setChosenLink] = useState("");
  const [subject, setSubject] = useState("");
  const [body, setBody] = useState("");
  const [errors, setErrors] = useState<Errors>({});
  const [failure, setFailure] = useState<string | null>(null);
  const attachments = useAttachments();
  const intent = useSendIntent();
  const open = useStaffOpenThread();
  const bodyRef = useRef<HTMLTextAreaElement>(null);

  const target = parseRecipient(recipient);
  const tenant = target?.kind === "owner" ? null : (tenants.data?.find((person) => person.id === target?.partyId) ?? null);
  const mandates = useMandantMandates(target?.kind === "owner" ? target.partyId : null);
  const linkOptions =
    target?.kind === "owner"
      ? [{ value: NO_LINK, label: "Sans mandat précis" }, ...(mandates.data ?? []).map((mandate) => ({ value: mandate.id, label: mandate.label }))]
      : (tenant?.leases ?? []).map((lease) => ({ value: lease.id, label: lease.label }));
  const link =
    chosenLink !== "" ? chosenLink : target?.kind === "owner" ? NO_LINK : tenant?.leases.length === 1 ? (tenant.leases[0]?.id ?? "") : "";
  const recipientDone = target !== null && (target.kind === "owner" || link !== "");
  const filled = [recipientDone, subject.trim() !== "", body.trim() !== ""].filter(Boolean).length;

  const options = [
    ...(mandants.data ?? []).map((person) => ({ value: `owner:${person.id}`, label: `${person.name}, mandant` })),
    ...(tenants.data ?? []).map((person) => ({ value: `tenant:${person.id}`, label: `${person.name}, locataire` })),
  ];
  const loadFailed = tenants.isError || mandants.isError;
  const clear = (key: keyof Errors) => {
    if (errors[key]) setErrors((current) => ({ ...current, [key]: undefined }));
  };

  const submit = async () => {
    const parsed = newMessageInputSchema.safeParse({ recipientId: target?.partyId ?? "", linkId: "", subject, body });
    const missingLink = target?.kind === "tenant" && link === "";
    if (!parsed.success || missingLink || target === null) {
      const next: Errors = missingLink ? { linkId: "Choisissez le bail concerné" } : {};
      for (const issue of parsed.success ? [] : parsed.error.issues) {
        const key = issue.path[0];
        if (key === "recipientId" || key === "subject" || key === "body") next[key] ??= issue.message;
      }
      setErrors(next);
      return;
    }
    setErrors({});
    setFailure(null);
    const linkId = link === NO_LINK ? null : link;
    const clientId = intent.clientIdFor(fingerprintOf([target.kind, target.partyId, linkId ?? "", parsed.data.subject, parsed.data.body], attachments.files));
    try {
      const thread = await open.mutateAsync({
        kind: target.kind,
        partyId: target.partyId,
        leaseId: target.kind === "tenant" ? linkId : null,
        mandateId: target.kind === "owner" ? linkId : null,
        subject: parsed.data.subject,
        body: parsed.data.body,
        files: attachments.files,
        clientId,
      });
      intent.settle();
      navigate(routes.thread(thread.id));
    } catch (error) {
      setFailure(staffSendFailureMessage(error));
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Messages", href: agenceRoutes.messages }, { label: "Nouveau message" }]}
        title="Nouveau message"
        subtitle={SUBTITLE}
        actions={
          <Button asChild variant="ghost">
            <Link href={apiMessagerieRoutes.newMessage}>
              <Icon icon={Users} />
              Écrire à un membre de l’équipe
            </Link>
          </Button>
        }
      />
      {loadFailed ? (
        <Alert tone="danger" title="La liste des destinataires n’a pas pu être chargée.">
          <Button variant="secondary" size="sm" className="mt-2" onClick={() => { void tenants.refetch(); if (withOwners) void mandants.refetch(); }}>
            Réessayer
          </Button>
        </Alert>
      ) : null}
      <form
        noValidate
        aria-label="Nouveau message"
        className="flex min-w-0 flex-col gap-3.5"
        onSubmit={(event) => {
          event.preventDefault();
          void submit();
        }}
      >
        <FormStepper
          steps={[
            { id: "message", label: "Message", done: filled === 3 },
            { id: "pieces", label: "Pièces jointes", done: attachments.files.length > 0 },
          ]}
        />
        <div className="grid min-w-0 items-start gap-3.5 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
          <StepAnchor id="message">
            <SectionCard title="Message">
              <div className="flex flex-col gap-3">
                <div className="flex flex-col gap-1">
                  <Select
                    label="Destinataire *"
                    searchable
                    searchPlaceholder="Rechercher une personne"
                    placeholder={tenants.isPending ? "Chargement des destinataires" : "Choisir un destinataire"}
                    value={recipient}
                    options={options}
                    onValueChange={(value) => { setRecipient(value); setChosenLink(""); clear("recipientId"); clear("linkId"); }}
                    {...(errors.recipientId ? { error: errors.recipientId } : {})}
                  />
                  <p className="text-caption text-fg-subtle">
                    Plusieurs destinataires ?{" "}
                    <Link href={agenceRoutes.campagneNew} className="inline-flex items-center gap-1 font-medium text-fg underline underline-offset-2">
                      <Icon icon={Megaphone} size={14} />
                      Créer une campagne
                    </Link>
                  </p>
                </div>
                <Select
                  label={target?.kind === "tenant" ? "Rattaché à *" : "Rattaché à"}
                  placeholder={target === null ? "Choisissez d’abord un destinataire" : "Choisir"}
                  disabled={target === null}
                  value={link}
                  options={linkOptions}
                  onValueChange={(value) => { setChosenLink(value); clear("linkId"); }}
                  {...(errors.linkId ? { error: errors.linkId } : mandates.isError ? { error: "Les mandats n’ont pas pu être chargés." } : {})}
                />
                <TextField
                  label="Sujet *"
                  placeholder={staffKindCopy[target?.kind ?? "tenant"].composeSubject}
                  value={subject}
                  maxLength={140}
                  onChange={(event) => { setSubject(event.target.value); clear("subject"); }}
                  {...(errors.subject ? { error: errors.subject } : {})}
                />
                <div className="flex flex-col gap-1.5">
                  <Textarea
                    ref={bodyRef}
                    label="Message *"
                    placeholder="Écrivez votre message"
                    rows={7}
                    className="min-h-40"
                    value={body}
                    onChange={(event) => { setBody(event.target.value); clear("body"); }}
                    {...(errors.body ? { error: errors.body } : {})}
                  />
                  <FormatToolbar fieldRef={bodyRef} value={body} onChange={setBody} disabled={open.isPending} />
                </div>
                <NoticeNotAFormalAct />
              </div>
            </SectionCard>
          </StepAnchor>
          <StepAnchor id="pieces">
            <SectionCard title="Pièces jointes">
              <AttachmentPicker attachments={attachments} variant="zone" disabled={open.isPending} />
              <AttachmentList files={attachments.files} onRemove={attachments.remove} />
            </SectionCard>
          </StepAnchor>
        </div>
        {failure ? <Alert tone="danger" title="Envoi impossible">{failure}</Alert> : null}
        <FactBar filled={filled} total={3}>
          <Button asChild variant="ghost">
            <Link href={agenceRoutes.messages}>Annuler</Link>
          </Button>
          <Button type="submit" loading={open.isPending}>
            <Icon icon={Send} />
            Envoyer
          </Button>
        </FactBar>
      </form>
    </>
  );
}
