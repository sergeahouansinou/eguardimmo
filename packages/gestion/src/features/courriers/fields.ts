import { addDays, formatDateFr, monthLabel, todayIso } from '../locataires/kit/dates';
import { tenantNameOf, unitFullLabel } from '../locataires/schemas';
import type { Tenant, Unit } from '../locataires/schemas';
import { leaseMoney } from '../baux/leaseRules';
import type { Lease } from '../baux/schemas';
import { DEFAULT_DUE_DELAY_DAYS } from './courrierVariables';
import { BAILLEUR } from './DocumentViewer';

export function templateValues({ tenant, unit, lease }: { tenant: Tenant | undefined; unit: Unit | undefined; lease: Lease | undefined }): Record<string, string> {
  const today = todayIso();
  const next = `${today.slice(0, 7)}-01`;
  const priced = lease?.unsupported === undefined ? lease : undefined;
  const amount = (pick: (known: Lease) => number): string => (priced ? leaseMoney(priced)(pick(priced)) : '');
  return {
    locataire: tenant ? tenantNameOf(tenant) : '',
    civilite: tenant?.civility ?? '',
    bien: unit ? unitFullLabel(unit) : '',
    adresse: tenant?.address && tenant.address !== '' ? tenant.address : `${BAILLEUR.address}, ${BAILLEUR.city}`,
    reference_bail: lease?.reference ?? '',
    loyer: amount((known) => known.rent + known.charges),
    'bail.loyer': amount((known) => known.rent),
    'bail.charges': amount((known) => known.charges),
    montant_impaye: amount((known) => (known.balance < 0 ? -known.balance : 0)),
    mois: monthLabel(today.slice(0, 7)),
    echeance: formatDateFr(next),
    date_limite: formatDateFr(addDays(today, DEFAULT_DUE_DELAY_DAYS)),
    date: formatDateFr(today),
    bailleur: BAILLEUR.name,
  };
}

export function activeLeaseOf(leases: readonly Lease[], tenantId: string): Lease | undefined {
  return leases.find((lease) => lease.tenantIds.includes(tenantId) && (lease.status === 'en_cours' || lease.status === 'preavis'));
}
