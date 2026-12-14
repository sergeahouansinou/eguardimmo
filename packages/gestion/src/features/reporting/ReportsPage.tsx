'use client';

import { SavedViews } from '@eguardimmo/shell';
import { ListCard, ListTabs, PageHeader } from '@eguardimmo/ui';
import { FileText, ScrollText } from 'lucide-react';
import { AllReports, AllReportsExport, useAllReports } from './AllReports';
import { BoardKpis } from './board/BoardKpis';
import { BoardExport, BoardPanel } from './board/BoardPanel';
import { BOARD_TABS, useBoardList } from './board/useBoardList';
import type { BoardTab } from './board/useBoardList';
import { useReportingPermissions } from './hooks';
import { reportingPaths } from './paths';
import { AgencyGate } from './parts';
import { LinkButton, useGestionNavigation } from '../locataires/kit';

const INITIAL_TAB: Record<string, BoardTab> = { generes: 'generated', envoyes: 'sent', tous: 'all' };

export function ReportsPage() {
  return (
    <AgencyGate>
      <ReportsContent />
    </AgencyGate>
  );
}

function ReportsContent() {
  const { Link, search } = useGestionNavigation();
  const permissions = useReportingPermissions();
  const list = useBoardList(INITIAL_TAB[search.get('onglet') ?? ''] ?? '');
  const all = useAllReports(list.tab === 'sent' ? 'published' : null);
  const board = list.board.data;
  const periodList = list.tab === 'pending' || list.tab === 'generated';
  const counts = {
    pending: board ? board.counts.to_generate + board.counts.draft : undefined,
    generated: board?.counts.generated,
    sent: board?.counts.sent_total,
    all: undefined,
  };
  const labels: Record<BoardTab, string> = { pending: 'À générer', generated: 'Générés', sent: 'Envoyés', all: 'Tous les comptes rendus' };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Comptes rendus' }]}
        title="Comptes rendus de gestion"
        subtitle="Un document par mandant : loyers encaissés, honoraires, reversement et impayés. Il est publié dans son espace propriétaire."
        actions={
          <>
            <LinkButton href={reportingPaths.statement()} variant="secondary" icon={FileText}>Relevé d’un mandant</LinkButton>
            {permissions.export ? (periodList ? <BoardExport list={list} /> : <AllReportsExport list={all} />) : null}
            <LinkButton href={reportingPaths.generate} variant="primary" icon={ScrollText}>Générer les comptes rendus</LinkButton>
          </>
        }
      />
      {board ? <BoardKpis board={board} /> : null}
      <ListCard aria-label="Liste des comptes rendus">
        <ListTabs
          label="Comptes rendus par état"
          value={list.tab}
          onValueChange={(value) => {
            list.patch({ tab: BOARD_TABS.find((tab) => tab === value) ?? 'all' });
            all.pages.reset();
          }}
          tabs={BOARD_TABS.map((value) => ({ value, label: labels[value], count: counts[value] }))}
          end={<SavedViews screen="comptes-rendus" filters={{ ...list.filters, tab: list.tab }} onApply={list.apply} />}
        >
          {periodList ? <BoardPanel list={list} /> : <AllReports list={all} />}
        </ListTabs>
      </ListCard>
    </>
  );
}
