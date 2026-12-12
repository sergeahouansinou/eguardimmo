import type { LeaseInput } from './schemas';

export interface RequiredProgress {
  filled: number;
  total: number;
}

export function requiredProgress(values: Pick<LeaseInput, 'unitId' | 'tenantIds' | 'start' | 'durationMonths' | 'rent' | 'charges' | 'deposit' | 'dueDay'>): RequiredProgress {
  const checks = [
    values.unitId.trim() !== '',
    values.tenantIds.length > 0,
    values.start.trim() !== '',
    values.durationMonths.trim() !== '',
    values.rent.trim() !== '',
    values.charges.trim() !== '',
    values.deposit.trim() !== '',
    values.dueDay.trim() !== '',
  ];
  return { filled: checks.filter(Boolean).length, total: checks.length };
}

export function progressLabel({ filled, total }: RequiredProgress): string {
  return `${String(filled)} ${filled > 1 ? 'champs obligatoires' : 'champ obligatoire'} sur ${String(total)} ${filled > 1 ? 'remplis' : 'rempli'}`;
}
