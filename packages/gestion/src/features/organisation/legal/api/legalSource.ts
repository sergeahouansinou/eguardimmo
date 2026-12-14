import type { ApiClient } from '@eguardimmo/api';
import { legalPermissions } from '../model';
import type { LegalRole } from '../model';
import type { LegalIdentitySource } from '../source';
import { LegalApiError, unexpectedResponse } from './legalErrors';
import { toLegalIdentity, toLegalPayload } from './legalMapping';
import { apiLegalIdentityResponse, apiOrganizationResponse, apiProfessionalCardsResponse } from './legalSchemas';
import { createLegalTransport } from './legalTransport';

export interface ApiLegalIdentitySourceOptions {
  client: ApiClient;
  organizationId: string | null;
  role: LegalRole | null;
}

export function createApiLegalIdentitySource({ client, organizationId, role }: ApiLegalIdentitySourceOptions): LegalIdentitySource {
  const transport = createLegalTransport(client, organizationId);
  const absolute = (path: string | null) => (path === null ? null : new URL(path, client.baseUrl).toString());
  const identity = async () => {
    try {
      return toLegalIdentity((await transport.get('/legal-identity', apiLegalIdentityResponse)).data);
    } catch (error) {
      if (error instanceof LegalApiError && error.code === 'legal_identity_not_found') return null;
      throw error;
    }
  };

  return {
    permissions: legalPermissions(role),
    load: async () => {
      const [{ data: organization }, current] = await Promise.all([transport.get('', apiOrganizationResponse), identity()]);
      return { country: organization.country, currency: organization.currency, identity: current, logoUrl: absolute(organization.logo_url) };
    },
    professionalCard: async () => {
      const query = new URLSearchParams({ subject_type: 'organization', subject_id: organizationId ?? '', per_page: '100' });
      const { data, meta } = await transport.get(`/documents/certificates?${query.toString()}`, apiProfessionalCardsResponse);
      const card = data.find((certificate) => certificate.type.semantic_key === 'professional_card');
      if (card) return { expiresOn: card.expires_on };
      if (meta.next_cursor !== null) throw unexpectedResponse('pagination');
      return null;
    },
    save: async (input) => toLegalIdentity((await transport.put('/legal-identity', apiLegalIdentityResponse, toLegalPayload(input))).data),
    uploadLogo: async (file) => {
      const body = new FormData();
      body.append('file', file);
      await transport.post('/logo', apiOrganizationResponse, body);
    },
    removeLogo: async () => {
      await transport.delete('/logo', apiOrganizationResponse);
    },
  };
}
