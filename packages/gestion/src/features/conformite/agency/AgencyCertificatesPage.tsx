'use client';

import { Alert, Button, Card, CardTitle, Checkbox, FilterBar, FilterButton, FilterOptions, Icon, ListCard, PageHeader } from '@eguardimmo/ui';
import { BadgeCheck, Building2, FileType, Plus } from 'lucide-react';
import { useState } from 'react';
import { plural } from '../../finances/recovery/debtLabels';
import { CursorPager, useCursorPages } from '../../finances/rent/CursorPager';
import { DescriptionList, LinkButton, useGestionNavigation } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { RegisterState } from '../../register/RegisterState';
import { AddCertificateDialog } from '../AddCertificateDialog';
import { useCertificateTypes, useCertificates, useCertificateSummary, useConformiteCurrency, useConformitePermissions } from '../hooks';
import { byUrgency, stateFilterLabel } from '../labels';
import { CERTIFICATE_STATES } from '../model';
import type { Certificate, CertificateState, CertificateSubject } from '../model';
import { conformitePaths } from '../paths';
import { RenewCertificateDialog } from '../RenewCertificateDialog';
import { useConformiteSource } from '../source';
import { useCertificateDownload } from '../useCertificateDownload';
import { useSubjectChoices } from '../useSubjects';
import { CertificateKpis } from './CertificateKpis';
import { CertificatesTable } from './CertificatesTable';

type Scope = 'organization' | 'all';

const SCOPE_LABELS: Readonly<Record<Scope, string>> = { organization: 'L’agence', all: 'Tous les objets' };

const nextSort = (sort: 'asc' | 'desc' | null): 'asc' | 'desc' | null => (sort === null ? 'asc' : sort === 'asc' ? 'desc' : null);

function ExpiryAlert({ certificate }: { certificate: Certificate }) {
  const expired = certificate.state === 'expired';
  return (
    <Alert tone={expired ? 'danger' : 'warning'} title={`${certificate.type.label}, ${expired ? 'expirée' : 'à renouveler'}`}>
      <span className="flex flex-wrap items-center justify-between gap-2">
        <span>{certificate.expiresOn ? `Échéance le ${formatDateFr(certificate.expiresOn)}.` : 'Sans échéance.'}</span>
        <LinkButton href={conformitePaths.certificate(certificate.id)} size="sm">Voir la pièce</LinkButton>
      </span>
    </Alert>
  );
}

export function AgencyCertificatesPage() {
  const { Link } = useGestionNavigation();
  const permissions = useConformitePermissions();
  const { organizationId } = useConformiteSource();
  const pages = useCursorPages();
  const [scope, setScope] = useState<Scope>('organization');
  const [state, setState] = useState<CertificateState | null>(null);
  const [typeId, setTypeId] = useState<string | null>(null);
  const [includeReplaced, setIncludeReplaced] = useState(false);
  const [sort, setSort] = useState<'asc' | 'desc' | null>(null);
  const [adding, setAdding] = useState(false);
  const [renewing, setRenewing] = useState<Certificate | null>(null);

  const subject: CertificateSubject | undefined = scope === 'organization' && organizationId !== null ? { type: 'organization', id: organizationId } : undefined;
  const summary = useCertificateSummary(subject);
  const certificates = useCertificates({
    cursor: pages.cursor,
    subject,
    state: state ?? undefined,
    typeId: typeId ?? undefined,
    includeReplaced: includeReplaced ? true : undefined,
  });
  const types = useCertificateTypes();
  const currency = useConformiteCurrency().data;
  const choices = useSubjectChoices();
  const download = useCertificateDownload();

  const items = certificates.data?.items;
  const nextCursor = certificates.data?.nextCursor ?? null;
  // Le serveur ne trie pas par nom : le tri n'est proposé que lorsque toute la liste est chargée.
  const sortable = pages.cursor === null && nextCursor === null;
  const rows = [...(items ?? [])].sort(sortable && sort ? (a, b) => a.type.label.localeCompare(b.type.label, 'fr') * (sort === 'asc' ? 1 : -1) : byUrgency);
  const filtered = state !== null || typeId !== null || includeReplaced;
  const typeLabel = types.data?.find((type) => type.id === typeId)?.label;
  const change = (apply: () => void) => {
    apply();
    pages.reset();
  };
  const addButton = permissions.write ? <Button onClick={() => { setAdding(true); }}><Icon icon={Plus} />Ajouter une pièce</Button> : null;
  const alert = summary.data?.alerts[0];

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Suivi' }, { label: 'Conformité' }]}
        title="Conformité"
        subtitle="Pièces qui autorisent l’agence à gérer des biens, avec leurs échéances."
        actions={addButton}
      />
      {alert ? <ExpiryAlert certificate={alert} /> : null}
      {summary.isError ? <Alert tone="danger" title="Les indicateurs de conformité n’ont pas pu être chargés" /> : null}
      {summary.data ? <CertificateKpis summary={summary.data} /> : null}
      <ListCard aria-label="Liste des pièces">
        <FilterBar
          summary={rows.length > 0 && sortable ? plural(rows.length, 'pièce', 'pièces') : null}
          end={<Checkbox label="Inclure les pièces remplacées" checked={includeReplaced} onChange={(event) => { change(() => { setIncludeReplaced(event.target.checked); }); }} />}
        >
          <FilterButton label="État" icon={BadgeCheck} value={state ? stateFilterLabel[state] : undefined} onClear={() => { change(() => { setState(null); }); }}>
            <FilterOptions
              single
              label="État"
              options={CERTIFICATE_STATES.map((value) => ({ value, label: stateFilterLabel[value] }))}
              selected={state ? [state] : []}
              onChange={(selected) => { change(() => { setState(CERTIFICATE_STATES.find((value) => value === selected[0]) ?? null); }); }}
            />
          </FilterButton>
          <FilterButton label="Type de pièce" icon={FileType} value={typeLabel} onClear={() => { change(() => { setTypeId(null); }); }}>
            <FilterOptions
              single
              label="Type de pièce"
              options={(types.data ?? []).map((type) => ({ value: type.id, label: type.label }))}
              selected={typeId ? [typeId] : []}
              onChange={(selected) => { change(() => { setTypeId(selected[0] ?? null); }); }}
            />
          </FilterButton>
          <FilterButton label="Concerne" icon={Building2} value={SCOPE_LABELS[scope]}>
            <FilterOptions
              single
              label="Concerne"
              options={[{ value: 'organization', label: SCOPE_LABELS.organization }, { value: 'all', label: SCOPE_LABELS.all }]}
              selected={[scope]}
              onChange={(selected) => { change(() => { setScope(selected[0] === 'all' ? 'all' : 'organization'); }); }}
            />
          </FilterButton>
        </FilterBar>
        <RegisterState
          rows={items?.length}
          isError={certificates.isError}
          errorTitle={certificates.error?.message ?? 'Les pièces n’ont pas pu être chargées'}
          loadingLabel="Chargement des pièces"
          filtered={filtered}
          onReset={() => { change(() => { setState(null); setTypeId(null); setIncludeReplaced(false); }); }}
          empty={{ icon: BadgeCheck, title: 'Aucune pièce', description: 'Ajoutez une assurance, une garantie financière ou la carte professionnelle pour suivre leurs échéances.', action: addButton }}
        >
          <CertificatesTable
            rows={rows}
            currency={currency}
            subjectLabel={(certificate) => choices.labelOf(certificate.subject)}
            sort={sort}
            onSort={sortable ? () => { setSort(nextSort(sort)); } : null}
            canWrite={permissions.write}
            onDownload={(certificate) => { void download(certificate); }}
            onRenew={setRenewing}
          />
        </RegisterState>
        <CursorPager pages={pages} nextCursor={nextCursor} label="Pagination des pièces" />
      </ListCard>
      <Card role="region" aria-labelledby="certificate-reminders-title" className="gap-2">
        <CardTitle as="h2" id="certificate-reminders-title">Rappels d’échéance</CardTitle>
        <DescriptionList
          termWidth="110px"
          items={[
            { term: 'Alertes', detail: 'À l’ouverture du délai de rappel propre à chaque type de pièce, puis à l’échéance. Les pièces rattachées à un bail n’en envoient pas.' },
            { term: 'Canal', detail: 'E-mail et notification dans l’application' },
          ]}
        />
      </Card>
      {permissions.write ? <AddCertificateDialog open={adding} onClose={() => { setAdding(false); }} /> : null}
      {permissions.write ? <RenewCertificateDialog certificate={renewing} onClose={() => { setRenewing(null); }} /> : null}
    </>
  );
}
