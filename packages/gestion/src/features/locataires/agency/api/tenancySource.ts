import type { ApiClient, Query } from '@eguardimmo/api';
import { toLibraryEntry } from '../../../conformite/library/api/libraryMapping';
import { apiLibraryPage } from '../../../conformite/library/api/librarySchemas';
import type { LibraryEntry } from '../../../conformite/library/model';
import { LocatairesApiError } from '../../api/apiErrors';
import { createTransport } from '../../api/apiTransport';
import { apiTenantDetailSchema, apiTenantPageSchema, apiTenantThreadsSchema } from './schemas';
import type { TenantDetail, TenantPage, TenantRow, TenantThread } from './schemas';

const EXPORT_PAGE_SIZE = 100;
const DETAIL_PAGE_SIZE = 25;
const THREADS_PAGE_SIZE = 50;

export interface TenancySource {
  tenants: (query: Query) => Promise<TenantPage>;
  allTenants: (query: Query) => Promise<TenantRow[]>;
  tenant: (partyId: string) => Promise<TenantDetail | null>;
  documents: (partyId: string, leaseIds: readonly string[]) => Promise<LibraryEntry[]>;
  threads: (partyId: string, leaseId: string | null) => Promise<TenantThread[]>;
}

export function createTenancySource({ client, organizationId }: { client: ApiClient; organizationId: string }): TenancySource {
  const transport = createTransport(client, organizationId);
  const tenants: TenancySource['tenants'] = (query) => transport.get('/reporting/tenants', apiTenantPageSchema, query);

  return {
    tenants,
    allTenants: async (query) => {
      const rows: TenantRow[] = [];
      let last = 1;
      for (let page = 1; page <= last; page += 1) {
        const result = await tenants({ ...query, page, per_page: EXPORT_PAGE_SIZE });
        rows.push(...result.data);
        last = result.meta.last_page;
      }
      return rows;
    },
    tenant: async (partyId) => {
      try {
        return (await transport.get(`/reporting/tenants/${encodeURIComponent(partyId)}`, apiTenantDetailSchema)).data;
      } catch (error) {
        if (error instanceof LocatairesApiError && error.kind === 'not_found') return null;
        throw error;
      }
    },
    documents: async (partyId, leaseIds) => {
      const subjects = [{ subject_type: 'party', subject_id: partyId }, ...leaseIds.map((id) => ({ subject_type: 'lease', subject_id: id }))];
      const pages = await Promise.all(subjects.map((subject) => transport.get('/documents/library', apiLibraryPage, { ...subject, per_page: DETAIL_PAGE_SIZE })));
      return pages.flatMap((page) => page.data.map(toLibraryEntry)).sort((a, b) => b.createdAt.localeCompare(a.createdAt));
    },
    threads: async (partyId, leaseId) => {
      const page = await transport.get('/conversations', apiTenantThreadsSchema, { kind: 'tenant', lease_id: leaseId, per_page: THREADS_PAGE_SIZE });
      return page.data.filter((thread) => thread.party.id === partyId);
    },
  };
}
