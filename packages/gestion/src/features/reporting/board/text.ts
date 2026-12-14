import { formatDateFr } from '../../locataires/kit/dates';
import { lowerMonth } from '../../finances/ownerfunds/overview/months';
import type { BoardRow } from './schemas';

export const ofMonth = (isoDate: string): string => {
  const name = lowerMonth(isoDate.slice(0, 7));
  return /^[ao]/.test(name) ? `d’${name}` : `de ${name}`;
};

export const lastSentText = (row: BoardRow): string =>
  row.last_sent ? `${formatDateFr(row.last_sent.published_at.slice(0, 10))}, ${lowerMonth(row.last_sent.period_start.slice(0, 7))}` : '—';
