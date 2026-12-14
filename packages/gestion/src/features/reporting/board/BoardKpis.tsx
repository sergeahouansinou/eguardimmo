'use client';

import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { plural } from '../labels';
import { formatDateFr } from '../../locataires/kit/dates';
import { ofMonth } from './text';
import type { ReportsBoard } from './schemas';

export function BoardKpis({ board }: { board: ReportsBoard }) {
  const { last_send: last, next_send: next } = board.kpis;
  return (
    <KpiGrid>
      <KpiCard label="À générer" value={String(board.counts.to_generate + board.counts.draft)} detail={`comptes rendus ${ofMonth(board.period.from)}`} />
      <KpiCard
        label="Dernier envoi"
        value={last ? formatDateFr(last.date) : '—'}
        detail={last ? `${plural(last.reports, 'compte rendu', 'comptes rendus')} ${ofMonth(last.period_start)}, lus ${String(last.read)} sur ${String(last.reports)}` : 'Aucun compte rendu publié'}
      />
      <KpiCard
        label="Prochain envoi"
        value={next ? formatDateFr(next.date) : '—'}
        detail={next ? (next.source === 'scheduled' ? 'publication planifiée' : 'avec les reversements') : 'Aucune date prévue'}
      />
    </KpiGrid>
  );
}
