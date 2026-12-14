'use client';

import { Alert, Button, Card, CardTitle, Icon } from '@eguardimmo/ui';
import { Download, RefreshCw } from 'lucide-react';
import { useState } from 'react';
import type { Currency } from '../../../format/money';
import { plural } from '../../finances/recovery/debtLabels';
import { DescriptionList, ListLoading, LoadError, NotFoundPanel, PageHeader, useGestionNavigation } from '../../locataires/kit';
import { addDays, formatDateFr, todayIso } from '../../locataires/kit/dates';
import { ConformiteApiError } from '../api/conformiteErrors';
import { canRenew } from '../CertificateActions';
import { useCertificate, useCertificateHistory, useCertificateSummary, useCertificateTypes, useConformiteCurrency, useConformitePermissions } from '../hooks';
import { expiryText, fieldLabel, remainingLabel } from '../labels';
import type { Certificate } from '../model';
import { conformitePaths } from '../paths';
import { RenewCertificateDialog } from '../RenewCertificateDialog';
import { StateBadge } from '../StateBadge';
import { useCertificateDownload } from '../useCertificateDownload';
import { useSubjectChoices } from '../useSubjects';
import { guaranteedAmount, validityText } from './format';

const CRUMBS = [{ label: 'Conformité', href: conformitePaths.certificates }];

export function AgencyCertificatePage({ id }: { id: string }) {
  const certificate = useCertificate(id);
  if (certificate.data) return <Detail certificate={certificate.data} />;
  if (certificate.isError && certificate.error instanceof ConformiteApiError && certificate.error.kind === 'not_found') {
    return (
      <>
        <PageHeader crumbs={[...CRUMBS, { label: 'Introuvable' }]} title="Pièce introuvable" />
        <NotFoundPanel title="Cette pièce n’existe pas" description="Elle a peut-être été supprimée ou le lien est incorrect." backHref={conformitePaths.certificates} backLabel="Retour à la conformité" />
      </>
    );
  }
  return (
    <>
      <PageHeader crumbs={[...CRUMBS, { label: 'Pièce' }]} title="Pièce" />
      {certificate.isError ? <LoadError title={certificate.error?.message ?? 'La pièce n’a pas pu être chargée'} /> : <ListLoading label="Chargement de la pièce" />}
    </>
  );
}

function valueText(key: string, value: unknown, certificate: Certificate, currency: Currency | undefined): string {
  if (key === 'guaranteed_amount') return guaranteedAmount(certificate, currency) ?? '—';
  if (typeof value === 'string') return value;
  if (typeof value === 'number') return String(value);
  if (typeof value === 'boolean') return value ? 'Oui' : 'Non';
  return '—';
}

function History({ certificate }: { certificate: Certificate }) {
  const { Link } = useGestionNavigation();
  const history = useCertificateHistory(certificate.id);
  return (
    <Card role="region" aria-labelledby="certificate-history-title" className="gap-3">
      <CardTitle as="h2" id="certificate-history-title">Historique</CardTitle>
      {history.isError ? <p role="alert" className="text-body text-fg-danger">{history.error?.message ?? 'L’historique n’a pas pu être chargé'}</p> : null}
      {!history.data && !history.isError ? <ListLoading label="Chargement de l’historique" /> : null}
      {history.data ? (
        <ul className="flex flex-col gap-2">
          {history.data.map((entry) => (
            <li key={entry.id} className="flex flex-wrap items-baseline justify-between gap-2">
              <span className="min-w-0">
                <b className="block text-body-strong text-fg">{entry.replacesId === null ? 'Pièce délivrée' : 'Pièce renouvelée'}</b>
                <span className="text-caption text-fg-subtle">{[formatDateFr(entry.issuedOn), entry.issuerName, entry.reference].filter(Boolean).join(' · ')}</span>
              </span>
              {entry.id === certificate.id ? (
                <span className="text-caption text-fg-subtle">Cette fiche</span>
              ) : (
                <Link href={conformitePaths.certificate(entry.id)} aria-label={`Voir la pièce du ${formatDateFr(entry.issuedOn)}`} className="text-action-on-subtle underline underline-offset-2">Voir</Link>
              )}
            </li>
          ))}
        </ul>
      ) : null}
    </Card>
  );
}

function Detail({ certificate }: { certificate: Certificate }) {
  const { Link } = useGestionNavigation();
  const permissions = useConformitePermissions();
  const choices = useSubjectChoices();
  const download = useCertificateDownload();
  const types = useCertificateTypes();
  const currency = useConformiteCurrency().data;
  const summary = useCertificateSummary(certificate.subject);
  const [renewing, setRenewing] = useState<Certificate | null>(null);
  const current = certificate.replacedById === null;
  const reminderDays = types.data?.find((type) => type.id === certificate.type.id)?.reminderDays ?? 0;
  const other = summary.data?.alerts.find((entry) => entry.id !== certificate.id);
  const subtitle = [certificate.reference, certificate.issuerName, validityText(certificate)].filter(Boolean).join(' · ');

  return (
    <>
      <PageHeader
        crumbs={[...CRUMBS, { label: certificate.type.label }]}
        title={certificate.type.label}
        badges={<StateBadge state={certificate.state} />}
        subtitle={subtitle}
        actions={certificate.storedFileId !== null ? <Button variant="secondary" onClick={() => { void download(certificate); }}><Icon icon={Download} />Télécharger</Button> : null}
      />
      {certificate.replacedById !== null ? (
        <Alert tone="info" title="Pièce renouvelée">
          Cette pièce a été remplacée par une pièce plus récente.{' '}
          <Link href={conformitePaths.certificate(certificate.replacedById)} className="underline underline-offset-2">Voir la pièce à jour</Link>
        </Alert>
      ) : null}
      {current && certificate.state !== 'valid' ? (
        <Alert tone={certificate.state === 'expired' ? 'danger' : 'warning'} title={certificate.state === 'expired' ? 'Pièce expirée' : 'Pièce à renouveler'}>
          {certificate.state === 'expired' ? 'Cette pièce n’est plus valable : renouvelez-la avec un nouveau justificatif.' : `Son échéance approche (${remainingLabel(certificate, todayIso()).toLowerCase()}).`}
        </Alert>
      ) : null}
      <div className="grid grid-cols-1 items-start gap-4 lg:grid-cols-[minmax(0,1fr)_340px]">
        <div className="flex min-w-0 flex-col gap-4">
          <History certificate={certificate} />
        </div>
        <aside className="flex min-w-0 flex-col gap-4">
          <Card role="region" aria-labelledby="certificate-facts-title" className="gap-3">
            <CardTitle as="h2" id="certificate-facts-title">La pièce</CardTitle>
            <DescriptionList
              termWidth="110px"
              items={[
                { term: 'Titulaire', detail: choices.labelOf(certificate.subject) },
                { term: 'Numéro', detail: certificate.reference ?? '—' },
                { term: 'Émetteur', detail: certificate.issuerName ?? '—' },
                { term: 'Délivrée le', detail: formatDateFr(certificate.issuedOn) },
                { term: 'Échéance', detail: expiryText(certificate.expiresOn) },
                ...Object.entries(certificate.values).map(([key, value]) => ({ term: fieldLabel(key), detail: valueText(key, value, certificate, currency) })),
                { term: 'Justificatif', detail: certificate.storedFileId !== null ? 'Fichier joint' : 'Aucun fichier joint' },
              ]}
            />
          </Card>
          {current ? (
            <Card role="region" aria-labelledby="certificate-renewal-title" className="gap-3">
              <CardTitle as="h2" id="certificate-renewal-title">Renouvellement</CardTitle>
              {certificate.expiresOn !== null && reminderDays > 0 ? (
                <p className="text-body text-fg-muted">{`Dépôt conseillé ${plural(reminderDays, 'jour', 'jours')} avant l’échéance, soit à partir du ${formatDateFr(addDays(certificate.expiresOn, -reminderDays))}.`}</p>
              ) : null}
              {other?.expiresOn ? (
                <p className="text-body text-fg-muted">{`« ${other.type.label} » ${other.state === 'expired' ? 'a expiré le' : 'doit être renouvelée avant le'} ${formatDateFr(other.expiresOn)}.`}</p>
              ) : null}
              {permissions.write ? (
                <div className="flex flex-col gap-2">
                  {other && canRenew(other) ? <Button variant="secondary" onClick={() => { setRenewing(other); }}><Icon icon={RefreshCw} />{`Renouveler « ${other.type.label} »`}</Button> : null}
                  <Button onClick={() => { setRenewing(certificate); }}><Icon icon={RefreshCw} />{`Renouveler « ${certificate.type.label} »`}</Button>
                </div>
              ) : null}
            </Card>
          ) : null}
        </aside>
      </div>
      {permissions.write ? <RenewCertificateDialog certificate={renewing} onClose={() => { setRenewing(null); }} /> : null}
    </>
  );
}
