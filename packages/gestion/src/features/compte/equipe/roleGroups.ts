import { ACCESS_LEVELS } from './roles';
import type { AccessLevel, RoleDomain } from './roles';
import type { Role } from './schemas';

interface DomainGroup {
  id: string;
  label: string;
  keys: readonly string[];
}

const DOMAIN_GROUPS: readonly DomainGroup[] = [
  { id: 'mandants', label: 'Mandants et mandats', keys: ['mandates', 'mandate_documents', 'mandate_defaults', 'parties', 'parties_followup', 'parties_sensitive', 'parties_anonymize'] },
  { id: 'biens', label: 'Biens, locataires et baux', keys: ['properties', 'leases', 'leases_followup', 'inspections', 'reporting_registers'] },
  { id: 'encaissements', label: 'Encaissements et impayés', keys: ['rent_collection', 'rent_operations', 'rent_refunds', 'recovery', 'invoices', 'credit_notes', 'online_payments'] },
  { id: 'reversements', label: 'Reversements et honoraires', keys: ['owner_funds', 'owner_funds_sensitive', 'banking', 'banking_accounts'] },
  { id: 'comptes-rendus', label: 'Comptes rendus aux mandants', keys: ['reporting', 'reporting_publish', 'reporting_export', 'reporting_assumptions', 'reporting_finance_export'] },
  { id: 'messages', label: 'Messages et campagnes', keys: ['messaging_external', 'messaging_moderation', 'campaigns', 'campaigns_send'] },
  { id: 'interventions', label: 'Interventions et devis', keys: ['maintenance', 'maintenance_invoices', 'maintenance_allocations', 'maintenance_payments'] },
  { id: 'documents', label: 'Documents', keys: ['documents'] },
  { id: 'equipe', label: 'Équipe et réglages', keys: ['team', 'activity_log', 'activity_detail', 'activity_export', 'support_access', 'privacy_requests', 'reference_data', 'saved_views', 'member_profile'] },
  { id: 'abonnement', label: 'Abonnement et facturation', keys: ['subscription', 'subscription_invoices', 'subscription_billing'] },
];

const OTHER_GROUP_ID = 'autres';

export interface GroupedLevel {
  level: AccessLevel;
  partial: boolean;
}

export interface GroupedRights {
  id: string;
  label: string;
  domainCount: number;
  levels: Record<Role, GroupedLevel>;
}

function summarize(domains: readonly RoleDomain[], role: Role): GroupedLevel {
  const ranks = domains.map((domain) => ACCESS_LEVELS.indexOf(domain.levels[role]));
  const highest = Math.max(...ranks);
  return { level: ACCESS_LEVELS[highest] ?? 'none', partial: ranks.some((rank) => rank !== highest) };
}

function build(id: string, label: string, domains: readonly RoleDomain[]): GroupedRights {
  const levels = {
    titulaire: summarize(domains, 'titulaire'),
    administrateur: summarize(domains, 'administrateur'),
    gestionnaire: summarize(domains, 'gestionnaire'),
    comptable: summarize(domains, 'comptable'),
  };
  return { id, label, domainCount: domains.length, levels };
}

export function groupRights(domains: readonly RoleDomain[]): GroupedRights[] {
  const grouped = new Set(DOMAIN_GROUPS.flatMap((group) => group.keys));
  const rows = DOMAIN_GROUPS.flatMap((group) => {
    const members = domains.filter((domain) => group.keys.includes(domain.key));
    return members.length === 0 ? [] : [build(group.id, group.label, members)];
  });
  const others = domains.filter((domain) => !grouped.has(domain.key));
  return others.length === 0 ? rows : [...rows, build(OTHER_GROUP_ID, 'Autres droits', others)];
}
