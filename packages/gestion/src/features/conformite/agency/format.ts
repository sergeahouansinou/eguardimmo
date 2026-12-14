import { formatMoney } from '../../../format/money';
import type { Currency } from '../../../format/money';
import { plural } from '../../finances/recovery/debtLabels';
import { daysBetween, formatDateFr } from '../../locataires/kit/dates';
import type { Certificate } from '../model';

const DAYS_ONLY_UNDER = 90;

function fullMonths(from: string, to: string): number {
  const [fromYear = 0, fromMonth = 0, fromDay = 0] = from.split('-').map(Number);
  const [toYear = 0, toMonth = 0, toDay = 0] = to.split('-').map(Number);
  return (toYear - fromYear) * 12 + (toMonth - fromMonth) - (toDay < fromDay ? 1 : 0);
}

export function timeLeft(expiresOn: string | null, today: string): string {
  if (expiresOn === null) return '—';
  const days = daysBetween(today, expiresOn);
  if (days < 0) return `Échue depuis ${plural(-days, 'jour', 'jours')}`;
  if (days === 0) return 'Aujourd’hui';
  return days <= DAYS_ONLY_UNDER ? plural(days, 'jour', 'jours') : `${String(fullMonths(today, expiresOn))} mois`;
}

export const validityText = (certificate: Pick<Certificate, 'expiresOn' | 'state'>): string => {
  if (certificate.expiresOn === null) return 'sans échéance';
  return `${certificate.state === 'expired' ? 'expirée depuis le' : 'valable jusqu’au'} ${formatDateFr(certificate.expiresOn)}`;
};

export function guaranteedAmount(certificate: Pick<Certificate, 'values'>, currency: Currency | undefined): string | null {
  const amount = certificate.values.guaranteed_amount;
  return currency !== undefined && typeof amount === 'number' && Number.isSafeInteger(amount) ? formatMoney(amount, currency) : null;
}
