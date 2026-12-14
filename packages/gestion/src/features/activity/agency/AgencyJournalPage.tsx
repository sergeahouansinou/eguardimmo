'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, EmptyState, ListCard, ListFooter, ListTabs, PageHeader } from '@eguardimmo/ui';
import { History } from 'lucide-react';
import { useState } from 'react';
import { useDebounced } from '../../biens/agency/hooks';
import { useCursorPages } from '../../finances/rent/CursorPager';
import { useGestionNavigation } from '../../locataires/kit';
import { QueryState } from '../../orgapi/QueryState';
import { useOrgTimezone, useRoleMatrix } from '../../orgapi/hooks';
import { todayIn } from '../../orgapi/zone';
import { canExportJournal, journalAccess } from '../access';
import { ActivityDetailDialog } from '../ActivityDetailDialog';
import { ActivityJournalPage } from '../ActivityJournalPage';
import { SUBJECT_ID_PARAM } from '../activityPaths';
import { ExportActivity } from '../ExportActivity';
import { rangeIssue } from '../filters';
import { useActivityEntries, useActivityRetry } from '../hooks';
import { ACTIVITY_GROUPS, PAGE_SIZE } from '../model';
import type { ActivityGroup } from '../model';
import { AgencyJournalFilters } from './AgencyJournalFilters';
import { AgencyJournalTable } from './AgencyJournalTable';
import { COLUMNS, DEFAULT_CRITERIA, fromSavedFilters, toFilters } from './criteria';
import type { Criteria } from './criteria';

const GROUP_LABELS: Readonly<Record<ActivityGroup, string>> = { money: 'Argent', rights: 'Droits et sécurité', documents: 'Documents et exports' };

export function AgencyJournalPage() {
  const matrix = useRoleMatrix();
  const { search } = useGestionNavigation();
  if (matrix.data === undefined || journalAccess(matrix.data) !== 'full' || search.get(SUBJECT_ID_PARAM)) return <ActivityJournalPage />;
  return <AgencyJournal canExport={canExportJournal(matrix.data)} />;
}

function AgencyJournal({ canExport }: { canExport: boolean }) {
  const { Link } = useGestionNavigation();
  const timezone = useOrgTimezone();
  const retry = useActivityRetry();
  const pages = useCursorPages();
  const [criteria, setCriteria] = useState<Criteria>(DEFAULT_CRITERIA);
  const [columns, setColumns] = useState<string[]>(() => COLUMNS.map((column) => column.value));
  const [perPage, setPerPage] = useState<number>(PAGE_SIZE);
  const [opened, setOpened] = useState<string | null>(null);
  const search = useDebounced(criteria.q);
  const today = timezone.data === undefined ? null : todayIn(timezone.data);
  const filters = toFilters(criteria, search, today ?? '2000-01-01');
  const ready = today !== null && rangeIssue(filters.from, filters.to) === null;
  const entries = useActivityEntries({ ...filters, cursor: pages.cursor, perPage, oldestFirst: criteria.oldestFirst, withCounts: true }, ready);
  const data = entries.data;
  const items = data?.items ?? [];
  const first = items.length === 0 ? 0 : (pages.page - 1) * perPage + 1;
  const last = items.length === 0 ? 0 : first + items.length - 1;

  const change = (patch: Partial<Criteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    pages.reset();
  };

  const content = () => {
    if (!data || timezone.data === undefined) {
      return <div className="p-4"><QueryState query={entries} label="Chargement du journal" title="Impossible de charger le journal" onRetry={retry} /></div>;
    }
    if (items.length === 0) {
      return (
        <EmptyState icon={History} title="Aucune entrée" description="Aucune entrée du journal ne correspond à la période et aux filtres choisis.">
          <Button variant="secondary" onClick={() => { change(DEFAULT_CRITERIA); }}>Réinitialiser les filtres</Button>
        </EmptyState>
      );
    }
    return (
      <AgencyJournalTable
        entries={items}
        timezone={timezone.data}
        visible={columns}
        oldestFirst={criteria.oldestFirst}
        onSortByDate={() => { change({ oldestFirst: !criteria.oldestFirst }); }}
        onOpen={setOpened}
      />
    );
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Pilotage' }, { label: 'Journal d’activité' }]}
        title="Journal d’activité"
        count={data?.counts?.all}
        subtitle="Qui a fait quoi, et quand. Le journal ne se modifie pas : droits, paiements et exports y sont tracés."
        actions={canExport && ready ? <ExportActivity filters={filters} /> : null}
      />
      <ListCard aria-label="Journal">
        <ListTabs
          label="Familles d’activité"
          value={criteria.group ?? 'all'}
          onValueChange={(next) => { change({ group: ACTIVITY_GROUPS.find((group) => group === next) ?? null }); }}
          tabs={[
            { value: 'all', label: 'Tout', count: data?.counts?.all },
            ...ACTIVITY_GROUPS.map((group) => ({ value: group, label: GROUP_LABELS[group], count: data?.counts?.[group] })),
          ]}
          end={<SavedViews screen="journal" filters={criteria} onApply={(saved) => { change(fromSavedFilters(saved)); }} />}
        >
          <AgencyJournalFilters criteria={criteria} onChange={change} total={data?.total} columns={columns} onColumnsChange={setColumns} />
          {content()}
          <ListFooter
            summary={data?.total === undefined ? '' : `Affichage de ${String(first)} à ${String(last)} sur ${String(data.total)}`}
            pageSize={perPage}
            onPageSizeChange={(size) => { setPerPage(size); pages.reset(); }}
            page={pages.page}
            hasPrevious={pages.page > 1}
            hasNext={data?.nextCursor != null}
            onPrevious={pages.previous}
            onNext={() => { if (data?.nextCursor) pages.next(data.nextCursor); }}
          />
        </ListTabs>
      </ListCard>
      <ActivityDetailDialog id={opened} timezone={timezone.data ?? 'UTC'} onClose={() => { setOpened(null); }} />
    </>
  );
}
