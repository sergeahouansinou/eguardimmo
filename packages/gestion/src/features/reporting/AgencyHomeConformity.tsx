'use client';

import { Alert, Button } from '@eguardimmo/ui';
import { Landmark, ShieldCheck } from 'lucide-react';
import type { Tone } from '@eguardimmo/shell';
import { reportingPaths } from './paths';
import { CardState } from './parts';
import { useConformiteSource } from '../conformite/source';
import { useCertificates } from '../conformite/hooks';
import type { Certificate } from '../conformite/model';
import { useTrustBalances } from '../finances/ownerfunds/overview/hooks';
import { ItemRow, SectionCard, useGestionNavigation } from '../locataires/kit';
import { formatDateFr, todayIso } from '../locataires/kit/dates';

const KINDS = [
  { key: 'professional_card', label: 'Carte professionnelle' },
  { key: 'financial_guarantee', label: 'Garantie financière' },
  { key: 'professional_liability', label: 'Assurance RCP' },
] as const;

interface Line {
  detail: string;
  badge: { label: string; tone: Tone };
}

function useOrganizationCertificates() {
  const { organizationId } = useConformiteSource();
  return useCertificates({ subject: { type: 'organization', id: organizationId ?? '' }, perPage: 100 });
}

const current = (items: readonly Certificate[]): Certificate[] => items.filter((certificate) => certificate.replacedById === null);

const latest = (items: readonly Certificate[], key: string): Certificate | undefined =>
  current(items)
    .filter((certificate) => certificate.type.semanticKey === key)
    .sort((a, b) => (b.expiresOn ?? '9999').localeCompare(a.expiresOn ?? '9999'))[0];

function certificateLine(certificate: Certificate | undefined): Line {
  if (!certificate) return { detail: 'Aucune pièce enregistrée', badge: { label: 'Manquante', tone: 'neutral' } };
  const date = certificate.expiresOn === null ? null : formatDateFr(certificate.expiresOn);
  if (certificate.state === 'expired') return { detail: `Expirée le ${date ?? '—'}`, badge: { label: 'Expirée', tone: 'danger' } };
  if (certificate.state === 'to_renew') return { detail: `Échéance le ${date ?? '—'}`, badge: { label: 'À renouveler', tone: 'warning' } };
  return { detail: date === null ? 'Sans échéance' : `Valable jusqu’au ${date}`, badge: { label: 'Valide', tone: 'success' } };
}

export function CertificateBanner() {
  const { Link } = useGestionNavigation();
  const certificates = useOrganizationCertificates();
  const items = certificates.data?.items ?? [];
  const urgent = KINDS.map((kind) => latest(items, kind.key))
    .filter((certificate): certificate is Certificate => certificate !== undefined && certificate.state !== 'valid')
    .sort((a, b) => (a.expiresOn ?? '').localeCompare(b.expiresOn ?? ''))[0];
  if (!urgent) return null;
  const expired = urgent.state === 'expired';
  return (
    <Alert tone={expired ? 'danger' : 'warning'} title={`${urgent.type.label}, ${expired ? 'expirée' : 'à renouveler'}`}>
      <span className="flex flex-wrap items-center justify-between gap-2">
        <span>{`Échéance le ${formatDateFr(urgent.expiresOn)}.`}</span>
        <Button size="sm" variant="secondary" asChild>
          <Link href={reportingPaths.conformity}>Voir la conformité</Link>
        </Button>
      </span>
    </Alert>
  );
}

function TrustLine() {
  const trust = useTrustBalances(todayIso(), 'mandant');
  if (trust.isPending) return null;
  const kpis = trust.data?.kpis;
  const line: Line =
    !kpis?.bank
      ? { detail: kpis ? 'Aucun compte mandants enregistré' : 'Solde non disponible', badge: { label: 'Non vérifiable', tone: 'neutral' } }
      : kpis.covered
        ? { detail: 'Fonds des mandants couverts', badge: { label: 'Conforme', tone: 'success' } }
        : { detail: 'Le compte ne couvre pas les fonds détenus', badge: { label: 'Écart de cantonnement', tone: 'danger' } };
  return <ItemRow icon={Landmark} tone={line.badge.tone} title="Comptes mandants" detail={line.detail} badge={line.badge} />;
}

export function ConformityPanel() {
  const certificates = useOrganizationCertificates();
  const items = certificates.data?.items ?? [];
  return (
    <SectionCard id="accueil-conformite" title="Conformité">
      <CardState query={certificates} loading="Chargement de la conformité" failure="Les pièces de conformité n’ont pas pu être chargées">
        <ul>
          {KINDS.map((kind) => {
            const line = certificateLine(latest(items, kind.key));
            return <ItemRow key={kind.key} icon={ShieldCheck} tone={line.badge.tone} title={kind.label} detail={line.detail} badge={line.badge} />;
          })}
          <TrustLine />
        </ul>
      </CardState>
    </SectionCard>
  );
}
