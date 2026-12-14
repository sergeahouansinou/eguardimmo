import type { BadgeTone } from '@eguardimmo/ui';
import type { DebtBucket, DebtorAccount, DebtReceivable, DebtRow, DebtSegment, NextStep, PaymentMeans, ReminderStatus, TimelineType } from './debtModel';
import { actLabel, receivableTitle } from './labels';

export const plural = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;

export const tenantLabel = (name: string | null): string => name ?? 'Locataire inconnu';

export const debtTitle = (row: DebtRow): string => row.unit?.reference ?? row.leaseReference;

export const nextStepLabel: Record<NextStep, string> = {
  first_reminder: 'Première relance à envoyer',
  second_reminder: 'Deuxième relance à faire',
  formal_notice: 'Mise en demeure à envoyer',
  transmission: 'Transmission à préparer',
  follow_up: 'Suivi en cours',
};

export const nextStepTone: Record<NextStep, BadgeTone> = {
  first_reminder: 'neutral',
  second_reminder: 'warning',
  formal_notice: 'danger',
  transmission: 'danger',
  follow_up: 'info',
};

export const reminderStatusLabel: Record<ReminderStatus, { label: string; tone: BadgeTone }> = {
  queued: { label: 'Confiée à la notification', tone: 'success' },
  already_reminded: { label: 'Déjà relancé aujourd’hui', tone: 'neutral' },
  no_account: { label: 'Sans compte : rien envoyé', tone: 'warning' },
  nothing_due: { label: 'Aucune somme échue', tone: 'neutral' },
};

export const bucketLabel: Record<DebtBucket, string> = { '0_30': '0 à 30 jours', '31_90': '31 à 90 jours', over_90: 'Plus de 90 jours' };

export const segmentLabel: Record<DebtSegment, string> = { lt_10: 'Moins de 10 jours', '10_19': '10 à 19 jours', '20_30': '20 à 30 jours', over_30: 'Plus de 30 jours' };

export const meansLabel: Record<PaymentMeans, string> = { transfer: 'virement', cheque: 'chèque', cash: 'espèces', direct_debit: 'prélèvement', card: 'carte' };

export const timelineLabel = (type: Exclude<TimelineType, 'installment' | 'invoice'>): string => {
  if (type === 'open') return 'Dossier ouvert';
  if (type === 'in_plan') return 'Passage en plan de paiement';
  if (type === 'closed') return 'Dossier clos';
  if (type === 'uncollectible') return 'Déclaré irrécouvrable';
  return actLabel[type];
};

export const receivableName = (item: DebtReceivable): string =>
  receivableTitle({ type: item.type, reference: item.reference, periodStart: item.period?.start ?? null, periodEnd: item.period?.end ?? null });

export const hasDebt = (account: DebtorAccount): boolean => account.balanceDue.amount > 0;
