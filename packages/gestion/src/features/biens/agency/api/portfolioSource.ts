import type { ApiClient, Query } from '@eguardimmo/api';
import { toLibraryEntry } from '../../../conformite/library/api/libraryMapping';
import { apiLibraryPage } from '../../../conformite/library/api/librarySchemas';
import type { LibraryPage } from '../../../conformite/library/model';
import type { PhotoUrl } from '../../api/apiMapping';
import { deleteUnitPhoto, fetchUnitPhotos, setUnitPhotoCover, toPhotoTiles, uploadUnitPhotos } from '../../api/apiPhotos';
import { isServerId } from '../../api/apiPayloads';
import { createTransport } from '../../api/apiTransport';
import { BiensError } from '../../errors';
import type { Photo } from '../../schemas/common';
import { apiPortfolioPageSchema, apiPortfolioUnitSchema } from './schemas';
import type { PortfolioPage, PortfolioUnit } from './schemas';

const DOCUMENTS_PAGE_SIZE = 25;

export interface PortfolioSource {
  portfolio: (query: Query) => Promise<PortfolioPage>;
  unit: (unitId: string) => Promise<PortfolioUnit | null>;
  photos: (unitId: string) => Promise<Photo[]>;
  addPhotos: (unitId: string, files: File[]) => Promise<void>;
  setPhotoCover: (unitId: string, photoId: string) => Promise<void>;
  deletePhoto: (unitId: string, photoId: string) => Promise<void>;
  documents: (unitId: string, cursor: string | null) => Promise<LibraryPage>;
  photoUrl: PhotoUrl;
}

export function createPortfolioSource({ client, organizationId }: { client: ApiClient; organizationId: string }): PortfolioSource {
  const transport = createTransport(client, organizationId);
  const photoUrl: PhotoUrl = (unitId, photoId) =>
    client.url(`/api/v1/org/${encodeURIComponent(organizationId)}/units/${encodeURIComponent(unitId)}/photos/${encodeURIComponent(photoId)}/file`);

  return {
    portfolio: (query) => transport.get('/reporting/portfolio', apiPortfolioPageSchema, query),
    unit: async (unitId) => {
      if (!isServerId(unitId)) return null;
      try {
        return (await transport.get(`/reporting/portfolio/${encodeURIComponent(unitId)}`, apiPortfolioUnitSchema)).data;
      } catch (error) {
        if (error instanceof BiensError && error.kind === 'not_found') return null;
        throw error;
      }
    },
    photos: async (unitId) => toPhotoTiles(unitId, await fetchUnitPhotos(transport, unitId), photoUrl),
    addPhotos: (unitId, files) => uploadUnitPhotos(transport, unitId, files),
    setPhotoCover: (unitId, photoId) => setUnitPhotoCover(transport, unitId, photoId),
    deletePhoto: (unitId, photoId) => deleteUnitPhoto(transport, unitId, photoId),
    documents: async (unitId, cursor) => {
      const page = await transport.get('/documents/library', apiLibraryPage, { subject_type: 'unit', subject_id: unitId, per_page: DOCUMENTS_PAGE_SIZE, cursor });
      return { items: page.data.map(toLibraryEntry), nextCursor: page.meta.next_cursor };
    },
    photoUrl,
  };
}
