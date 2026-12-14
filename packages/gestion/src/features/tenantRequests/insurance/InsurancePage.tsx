'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, ColumnsMenu, ExportButton, FilterBar, Icon, KpiCard, KpiGrid, ListCard, ListTabs, PageHeader, SelectionBar, useSelection } from '@eguardimmo/ui';
import { BellRing, Check, CircleCheck, Clock, Eye, FileWarning, House, Send, ShieldCheck, UserRound, X } from 'lucide-react';
import { useState } from 'react';
import { plural } from '../../finances/recovery/debtLabels';
import { useDebounced } from '../../locataires/agency/hooks';
import { useGestionNavigation, useNotify } from '../../locataires/kit';
import type { ActionItem } from '../../locataires/kit/ActionMenu';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { formatDateFr } from '../../locataires/kit/dates';
import { allPages, nextSorting } from '../../register/model';
import { RegisterFooter, RegisterState } from '../../register/RegisterState';
import { locatairesPaths } from '../../locataires/paths';
import { RoleGate, canManage } from '../shared/access';
import { ConfirmAction } from '../shared/parts/ConfirmAction';
import { AttestationDialog } from './AttestationDialog';
import { INSURANCE_COLUMNS, InsuranceTable } from './InsuranceTable';
import { InsuranceFilters, InsuranceTokens } from './InsuranceFilters';
import { RejectDialog } from './RejectDialog';
import { RemindConfirm } from './RemindConfirm';
import { useAcceptInsurance, useInsuranceRegister, useRemindMany } from './hooks';
import { DEFAULT_REGISTER_CRITERIA, MAX_REMINDERS, REGISTER_VIEWS, hasRegisterFilters, registerCriteriaFromSaved, registerQuery } from './register';
import type { BulkReminderOutcome, RegisterCriteria, RegisterRow } from './register';
import { REGISTER_CSV_HEADERS, namesDetail, registerCsvRow, tenantNames } from './registerView';
import { useInsuranceSource } from './source';

const CRUMBS = [{ label: 'Suivi' }, { label: 'Conformité', href: '/conformite' }, { label: 'Assurances des locataires' }];
const VIEW_LABELS: Readonly<Record<(typeof REGISTER_VIEWS)[number], string>> = { to_process: 'À traiter', all: 'Toutes' };
export const INSURANCE_EXPORT_FILE = 'assurances-locataires.csv';

export function InsurancePage() {
  return (
    <RoleGate allowed={canManage} title="Assurances des locataires" crumbs={CRUMBS} message="Les attestations d’assurance déposées par les locataires sont réservées au propriétaire, à l’administrateur et au gestionnaire de l’organisation.">
      <InsuranceContent />
    </RoleGate>
  );
}

type Pending = { kind: 'view' | 'accept' | 'reject' | 'remind'; row: RegisterRow } | { kind: 'bulk'; leaseIds: readonly string[] } | null;

const SKIP_REASONS: Readonly<Record<string, string>> = {
  insurance_reminder_too_soon: 'relance de moins de 7 jours',
  insurance_submission_not_allowed: 'bail qui n’accepte plus de dépôt',
};

function outcomeText({ sent, skipped }: BulkReminderOutcome): string {
  const done = `${plural(sent.length, 'relance envoyée', 'relances envoyées')}.`;
  if (skipped.length === 0) return done;
  const reasons = [...new Set(skipped.map((entry) => SKIP_REASONS[entry.code] ?? 'refus du serveur'))].join(', ');
  return `${done} ${plural(skipped.length, 'bail non relancé', 'baux non relancés')} : ${reasons}.`;
}

function InsuranceContent() {
  const { Link, push } = useGestionNavigation();
  const notify = useNotify();
  const source = useInsuranceSource();
  const accept = useAcceptInsurance();
  const remindMany = useRemindMany();
  const [criteria, setCriteria] = useState<RegisterCriteria>(DEFAULT_REGISTER_CRITERIA);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => INSURANCE_COLUMNS.map((column) => column.value));
  const [pending, setPending] = useState<Pending>(null);
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(criteria.search);
  const query = registerQuery({ ...criteria, search });
  const register = useInsuranceRegister({ ...query, page, per_page: perPage });
  const data = register.data;
  const rows = data?.data ?? [];
  const selection = useSelection(rows.map((row) => row.lease.id));
  const remindable = rows.filter((row) => selection.isSelected(row.lease.id) && row.state !== 'conforming').map((row) => row.lease.id);

  const change = (patch: Partial<RegisterCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
    selection.clear();
  };
  const goTo = (next: number) => { setPage(next); selection.clear(); };
  const reset = () => { change({ ...DEFAULT_REGISTER_CRITERIA, view: criteria.view }); };
  const close = () => { setPending(null); };
  const remindAll = (leaseIds: readonly string[]) => { setPending({ kind: 'bulk', leaseIds: leaseIds.slice(0, MAX_REMINDERS) }); };

  const exportCsv = async () => {
    setExporting(true);
    try {
      const all = await allPages((next) => source.register({ ...query, page: next, per_page: 100 }));
      downloadCsv(INSURANCE_EXPORT_FILE, toCsv(REGISTER_CSV_HEADERS, all.map(registerCsvRow)));
      notify({ title: 'Export prêt', description: `${plural(all.length, 'bail exporté', 'baux exportés')} dans ${INSURANCE_EXPORT_FILE}.` });
    } catch (error) {
      notify({ tone: 'danger', title: 'Export impossible', description: error instanceof Error ? error.message : 'Réessayez dans un instant.' });
    } finally {
      setExporting(false);
    }
  };

  const actionsFor = (row: RegisterRow): ActionItem[] => {
    const submission: ActionItem[] = row.pending_submission_id === null
      ? []
      : [
          { id: 'view', label: 'Voir l’attestation déposée', icon: Eye, onSelect: () => { setPending({ kind: 'view', row }); } },
          { id: 'accept', label: 'Accepter l’attestation', icon: Check, onSelect: () => { setPending({ kind: 'accept', row }); } },
          { id: 'reject', label: 'Refuser l’attestation', icon: X, tone: 'danger', onSelect: () => { setPending({ kind: 'reject', row }); } },
        ];
    const reminder: ActionItem[] = row.state === 'conforming'
      ? []
      : [
          {
            id: 'remind',
            label: row.remind_available_on === null ? 'Réclamer l’attestation' : `Relance possible le ${formatDateFr(row.remind_available_on)}`,
            icon: BellRing,
            disabled: row.remind_available_on !== null,
            onSelect: () => { setPending({ kind: 'remind', row }); },
          },
        ];
    const [tenant] = row.tenants;
    return [
      ...submission,
      ...reminder,
      { id: 'lease', label: 'Voir le bail', icon: House, onSelect: () => { push(`/baux/${row.lease.id}`); } },
      ...(tenant ? [{ id: 'tenant', label: 'Voir le locataire', icon: UserRound, onSelect: () => { push(locatairesPaths.detail(tenant.id)); } }] : []),
    ];
  };

  const kpis = data?.kpis;
  const target = pending && pending.kind !== 'bulk' ? pending.row : null;
  const targetName = target ? tenantNames(target) : '';
  const submission = target?.pending_submission_id ? { id: target.pending_submission_id, insurer: target.insurer ?? '' } : null;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={CRUMBS}
        title="Assurances des locataires"
        count={data?.counts.all}
        subtitle="Attestations d’assurance habitation à jour, à réclamer ou expirées."
        actions={
          <>
            <ExportButton disabled={!data || data.counts.all === 0 || exporting} onExport={() => { void exportCsv(); }} />
            {kpis && kpis.missing.count > 0 ? (
              <Button onClick={() => { remindAll(kpis.missing.lease_ids); }}>
                <Icon icon={Send} />
                Réclamer les attestations
              </Button>
            ) : null}
          </>
        }
      />
      {kpis ? (
        <KpiGrid>
          <KpiCard label="À jour" icon={ShieldCheck} value={kpis.conforming} detail={`sur ${plural(kpis.total, 'bail', 'baux')}`} />
          <KpiCard
            label="Manquantes"
            icon={FileWarning}
            tone={kpis.missing.count > 0 ? 'danger' : 'default'}
            value={kpis.missing.count}
            detail={namesDetail(kpis.missing.count, kpis.missing.names)}
            {...(kpis.missing.count > 0 ? { action: 'Réclamer', onSelect: () => { remindAll(kpis.missing.lease_ids); } } : {})}
          />
          <KpiCard label={`Expirent sous ${String(kpis.expiring.days)} jours`} icon={Clock} value={kpis.expiring.count} detail={namesDetail(kpis.expiring.count, kpis.expiring.names)} />
          <KpiCard label="Relances envoyées" icon={CircleCheck} value={kpis.reminders_this_month} detail="ce mois-ci" />
        </KpiGrid>
      ) : null}
      <ListCard aria-label="Liste des assurances">
        <ListTabs
          label="Filtrer les assurances"
          value={criteria.view}
          onValueChange={(next) => { change({ view: REGISTER_VIEWS.find((view) => view === next) ?? 'all' }); }}
          tabs={REGISTER_VIEWS.map((view) => ({ value: view, label: VIEW_LABELS[view], count: data?.counts[view] }))}
          end={<SavedViews screen="assurances" filters={{ ...criteria }} onApply={(saved) => { change(registerCriteriaFromSaved(saved)); }} />}
        >
          <FilterBar
            summary={data ? plural(data.meta.total, 'résultat', 'résultats') : null}
            end={
              <ColumnsMenu
                columns={INSURANCE_COLUMNS.map((column) => ({ value: column.value, label: column.label, locked: column.locked ?? false }))}
                visible={columns}
                onChange={setColumns}
              />
            }
          >
            <InsuranceFilters criteria={criteria} facets={data?.facets} onChange={change} />
          </FilterBar>
          <InsuranceTokens criteria={criteria} facets={data?.facets} onChange={change} onClearAll={reset} />
          <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
            {remindable.length > 0 ? (
              <Button variant="nav" size="sm" onClick={() => { remindAll(remindable); }}>Réclamer les attestations</Button>
            ) : null}
          </SelectionBar>
          <RegisterState
            rows={data?.data.length}
            isError={register.isError}
            errorTitle="Impossible de charger les assurances des locataires"
            loadingLabel="Chargement des assurances"
            filtered={hasRegisterFilters(criteria)}
            onReset={reset}
            empty={
              criteria.view === 'to_process'
                ? { icon: ShieldCheck, title: 'Rien à traiter', description: 'Aucune attestation n’est manquante, proche de son échéance ou à examiner.' }
                : { icon: ShieldCheck, title: 'Aucun bail à suivre', description: 'Les logements loués apparaissent ici avec leur attestation d’assurance.' }
            }
          >
            <InsuranceTable
              rows={rows}
              visible={columns}
              criteria={criteria}
              onSort={(sort) => { change(nextSorting(criteria, sort)); }}
              selection={selection}
              actionsFor={actionsFor}
            />
          </RegisterState>
          {data && rows.length > 0 ? <RegisterFooter meta={data.meta} shown={rows.length} onPage={goTo} onPerPage={(size) => { setPerPage(size); goTo(1); }} /> : null}
        </ListTabs>
      </ListCard>
      <AttestationDialog submission={pending?.kind === 'view' ? submission : null} tenant={targetName} onClose={close} />
      <RejectDialog submission={pending?.kind === 'reject' ? submission : null} tenant={targetName} onClose={close} />
      <ConfirmAction
        open={pending?.kind === 'accept'}
        title="Accepter cette attestation ?"
        description={`Une pièce de conformité « assurance habitation » est créée pour le bail ${target?.lease.reference ?? ''} dans la même opération, avec les dates déposées.`}
        confirmLabel="Accepter l’attestation"
        failureTitle="Attestation non acceptée"
        run={async () => {
          if (submission === null) return;
          await accept.mutateAsync(submission.id);
          notify({ title: 'Attestation acceptée', description: 'La pièce de conformité est créée et la couverture du bail est à jour.' });
        }}
        onClose={close}
      />
      <ConfirmAction
        open={pending?.kind === 'bulk'}
        title="Réclamer les attestations ?"
        description={`Les locataires de ${plural(pending?.kind === 'bulk' ? pending.leaseIds.length : 0, 'bail', 'baux')} reçoivent une demande de dépôt. Une seule relance est possible par période de 7 jours et par bail. Ce n’est pas une mise en demeure.`}
        confirmLabel="Envoyer les relances"
        failureTitle="Relances non envoyées"
        run={async () => {
          if (pending?.kind !== 'bulk') return;
          const outcome = await remindMany.mutateAsync(pending.leaseIds);
          selection.clear();
          notify({ title: 'Demande traitée', description: outcomeText(outcome) });
        }}
        onClose={close}
      />
      <RemindConfirm leaseId={target?.lease.id ?? ''} open={pending?.kind === 'remind'} onClose={close} />
    </>
  );
}
