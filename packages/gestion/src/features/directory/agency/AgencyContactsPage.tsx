'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, ColumnsMenu, ExportButton, FilterBar, Icon, ListCard, ListTabs, PageHeader } from '@eguardimmo/ui';
import { BookUser, Plus, Upload } from 'lucide-react';
import { useState } from 'react';
import { plural } from '../../finances/recovery/debtLabels';
import { useDebounced } from '../../locataires/agency/hooks';
import { LinkButton, errorMessage, useGestionNavigation, useNotify } from '../../locataires/kit';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { todayIso } from '../../locataires/kit/dates';
import { allPages, nextSorting } from '../../register/model';
import { RegisterFooter, RegisterState } from '../../register/RegisterState';
import { useRegisterQuery } from '../../register/useRegisterQuery';
import { DIRECTORY_ROOT, useDirectoryPermissions } from '../hooks';
import { ImportDialog } from '../ImportDialog';
import { DirectoryGate } from '../parts';
import { directoryPaths } from '../paths';
import { useDirectorySource } from '../source';
import { ContactFilters, ContactTokens } from './ContactFilters';
import { CONTACT_COLUMNS, ContactsTable } from './ContactsTable';
import { CONTACT_CSV_HEADERS, DEFAULT_CONTACT_CRITERIA, REGISTER_VIEWS, contactCriteriaFromSaved, contactCsvRow, contactRegisterQuery, hasContactFilters } from './register';
import type { ContactCriteria } from './register';

const VIEW_LABELS: Readonly<Record<(typeof REGISTER_VIEWS)[number], string>> = { all: 'Tous', craftsman: 'Artisans', syndic: 'Syndics', guarantor: 'Garants', other: 'Autres' };

export function AgencyContactsPage() {
  return (
    <DirectoryGate need="read" title="Contacts">
      <Content />
    </DirectoryGate>
  );
}

function Content() {
  const { Link } = useGestionNavigation();
  const permissions = useDirectoryPermissions();
  const source = useDirectorySource();
  const notify = useNotify();
  const [criteria, setCriteria] = useState<ContactCriteria>(DEFAULT_CONTACT_CRITERIA);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => CONTACT_COLUMNS.map((column) => column.value));
  const [importing, setImporting] = useState(false);
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(criteria.search);
  const query = { ...contactRegisterQuery({ ...criteria, search }), page, per_page: perPage };
  const register = useRegisterQuery([...DIRECTORY_ROOT, 'register', query], () => source.register(query));
  const data = register.data;
  const rows = data?.data ?? [];

  const change = (patch: Partial<ContactCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
  };
  const reset = () => { change({ ...DEFAULT_CONTACT_CRITERIA, view: criteria.view }); };

  const exportCsv = async () => {
    setExporting(true);
    try {
      const all = await allPages((next) => source.register({ ...contactRegisterQuery(criteria), page: next, per_page: 100 }));
      downloadCsv(`contacts-${todayIso()}.csv`, toCsv(CONTACT_CSV_HEADERS, all.map(contactCsvRow)));
    } catch (error) {
      notify({ tone: 'danger', title: 'Export impossible', description: errorMessage(error) });
    } finally {
      setExporting(false);
    }
  };

  const newContact = permissions.write ? <LinkButton href={directoryPaths.contactNew} variant="primary" icon={Plus}>Nouveau contact</LinkButton> : null;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Gestion' }, { label: 'Contacts' }]}
        title="Contacts"
        count={data?.counts.all}
        subtitle="Artisans, syndics, notaires, assureurs et garants, rattachés aux biens qu’ils suivent."
        actions={
          <>
            <ExportButton disabled={!data || data.meta.total === 0 || exporting} onExport={() => { void exportCsv(); }} />
            {permissions.write ? (
              <Button variant="secondary" onClick={() => { setImporting(true); }}>
                <Icon icon={Upload} />
                Importer un CSV
              </Button>
            ) : null}
            {newContact}
          </>
        }
      />
      <ListCard aria-label="Liste des contacts">
        <ListTabs
          label="Vues"
          value={criteria.view}
          onValueChange={(next) => { change({ view: REGISTER_VIEWS.find((view) => view === next) ?? 'all' }); }}
          tabs={REGISTER_VIEWS.map((view) => ({ value: view, label: VIEW_LABELS[view], count: data?.counts[view] }))}
          end={<SavedViews screen="contacts" filters={{ ...criteria }} onApply={(saved) => { change(contactCriteriaFromSaved(saved)); }} />}
        >
          <FilterBar
            summary={data ? plural(data.meta.total, 'résultat', 'résultats') : null}
            end={<ColumnsMenu columns={CONTACT_COLUMNS} visible={columns} onChange={setColumns} />}
          >
            <ContactFilters criteria={criteria} facets={data?.facets} onChange={change} />
          </FilterBar>
          <ContactTokens criteria={criteria} facets={data?.facets} onChange={change} onClearAll={reset} />
          <RegisterState
            rows={data?.data.length}
            isError={register.isError}
            errorTitle="Impossible de charger les contacts"
            loadingLabel="Chargement des contacts"
            filtered={hasContactFilters(criteria)}
            onReset={reset}
            empty={{ icon: BookUser, title: 'Aucun contact pour le moment', description: 'Créez le premier ou importez un fichier CSV.', action: newContact }}
          >
            <ContactsTable rows={rows} visible={columns} criteria={criteria} canWrite={permissions.write} onSort={(sort) => { change(nextSorting(criteria, sort)); }} />
          </RegisterState>
          {register.isError ? <div className="flex justify-center p-3"><Button variant="secondary" size="sm" onClick={register.refetch}>Réessayer</Button></div> : null}
          {data && rows.length > 0 ? <RegisterFooter meta={data.meta} shown={rows.length} onPage={setPage} onPerPage={(size) => { setPerPage(size); setPage(1); }} /> : null}
        </ListTabs>
      </ListCard>
      <ImportDialog open={importing} onClose={() => { setImporting(false); }} />
    </>
  );
}
