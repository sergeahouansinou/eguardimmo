'use client';

import { Button, IconButton, Tooltip } from '@eguardimmo/ui';
import { Download, FileText, ShieldCheck } from 'lucide-react';
import { useLibraryDownload } from '../../../conformite/library/hooks';
import { isReadable, libraryKindLabel, scanBadge } from '../../../conformite/library/labels';
import type { LibraryEntry } from '../../../conformite/library/model';
import { libraryPaths } from '../../../conformite/library/paths';
import { saveBlob } from '../../../finances/rent/download';
import { ItemRow, SectionCard } from '../../kit/ItemRow';
import { LinkButton } from '../../kit/PageHeader';
import { formatDateFr } from '../../kit/dates';
import { errorMessage, useNotify } from '../../kit/notify';
import { ListLoading, LoadError } from '../../kit/states';
import type { TenantDetail } from '../api/schemas';
import { useTenantDocuments } from '../hooks';

function insuranceRow(insurance: TenantDetail['insurance']) {
  if (!insurance || insurance.state === 'not_required') return null;
  const until = insurance.until ? formatDateFr(insurance.until) : null;
  if (insurance.state === 'missing') return { detail: 'Aucune attestation reçue', badge: { label: 'Manquante', tone: 'warning' as const } };
  if (insurance.state === 'expired') return { detail: until ? `Expirée depuis le ${until}` : 'Expirée', badge: { label: 'Expirée', tone: 'danger' as const } };
  return { detail: until ? `À renouveler le ${until}` : 'En cours de validité', badge: { label: 'À jour', tone: 'success' as const } };
}

export interface DocumentsCardProps {
  tenant: TenantDetail;
  limit?: number;
  onSeeAll?: () => void;
}

export function DocumentsCard({ tenant, limit, onSeeAll }: DocumentsCardProps) {
  const query = useTenantDocuments(tenant.id, tenant.leases.map((lease) => lease.id));
  const download = useLibraryDownload();
  const notify = useNotify();
  const insurance = insuranceRow(tenant.insurance);

  const fetchFile = async (entry: LibraryEntry) => {
    try {
      saveBlob((await download.mutateAsync(entry)).blob, entry.file.name);
    } catch (error) {
      notify({ tone: 'danger', title: 'Téléchargement impossible', description: errorMessage(error) });
    }
  };

  const content = () => {
    if (query.isError) return <LoadError title="Les documents n’ont pas pu être chargés" />;
    if (!query.data) return <ListLoading label="Chargement des documents" />;
    if (query.data.length === 0 && !insurance) return <p className="py-3 text-body text-fg-subtle">Aucun document dans le dossier.</p>;
    return (
      <ul>
        {insurance ? <ItemRow icon={ShieldCheck} tone={insurance.badge.tone} title="Attestation d’assurance" detail={insurance.detail} badge={insurance.badge} /> : null}
        {query.data.slice(0, limit).map((entry) => (
          <ItemRow
            key={entry.id}
            icon={FileText}
            title={entry.file.name}
            detail={`${libraryKindLabel[entry.kind]} · ajouté le ${formatDateFr(entry.createdAt)}${isReadable(entry.file.scanStatus) ? '' : ` · ${scanBadge[entry.file.scanStatus].label}`}`}
            trailing={
              isReadable(entry.file.scanStatus) ? (
                <Tooltip content="Télécharger">
                  <IconButton label={`Télécharger ${entry.file.name}`} icon={Download} onClick={() => { void fetchFile(entry); }} />
                </Tooltip>
              ) : null
            }
          />
        ))}
      </ul>
    );
  };

  return (
    <SectionCard
      id="loc-dossier"
      title="Dossier du locataire"
      aside={
        <span className="flex flex-wrap items-center gap-3">
          <LinkButton href={libraryPaths.add} variant="link" size="sm">
            Ajouter
          </LinkButton>
          {onSeeAll ? (
            <Button variant="link" size="sm" onClick={onSeeAll}>
              {`Tout voir, ${String(tenant.counts.documents)}`}
            </Button>
          ) : null}
        </span>
      }
    >
      {content()}
    </SectionCard>
  );
}
