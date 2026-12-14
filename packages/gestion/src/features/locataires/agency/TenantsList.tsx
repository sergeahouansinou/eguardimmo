'use client';

import { Button, EmptyState, ListFooter } from '@eguardimmo/ui';
import { SearchX, Users } from 'lucide-react';
import type { ReactNode } from 'react';
import { ListLoading, LoadError } from '../kit/states';
import { useGestionNavigation } from '../kit/navigation';
import { locatairesPaths } from '../paths';
import type { TenantPage } from './api/schemas';

export const PAGE_SIZES = [25, 50, 100] as const;

export interface TenantsListStateProps {
  data: TenantPage | undefined;
  isError: boolean;
  filtered: boolean;
  onReset: () => void;
  children: ReactNode;
}

export function TenantsListState({ data, isError, filtered, onReset, children }: TenantsListStateProps) {
  const { Link } = useGestionNavigation();
  if (isError) return <div className="p-4"><LoadError title="Les locataires n’ont pas pu être chargés" /></div>;
  if (!data) return <div className="p-4"><ListLoading label="Chargement des locataires" /></div>;
  if (data.data.length > 0) return children;
  if (filtered) {
    return (
      <EmptyState icon={SearchX} title="Aucun locataire ne correspond" description="Modifiez la recherche ou retirez des filtres pour élargir la liste.">
        <Button variant="secondary" onClick={onReset}>
          Réinitialiser les filtres
        </Button>
      </EmptyState>
    );
  }
  return (
    <EmptyState icon={Users} title="Aucun locataire dans cette vue" description="Les locataires apparaissent ici dès qu’ils sont ajoutés.">
      <Button asChild>
        <Link href={locatairesPaths.create}>Ajouter un locataire</Link>
      </Button>
    </EmptyState>
  );
}

export interface TenantsFooterProps {
  meta: TenantPage['meta'];
  shown: number;
  page: number;
  perPage: number;
  onPage: (page: number) => void;
  onPerPage: (perPage: number) => void;
}

export function TenantsFooter({ meta, shown, page, perPage, onPage, onPerPage }: TenantsFooterProps) {
  const first = (page - 1) * perPage + 1;
  return (
    <ListFooter
      summary={`Affichage de ${String(first)} à ${String(first + shown - 1)} sur ${String(meta.total)}`}
      pageSize={perPage}
      pageSizes={PAGE_SIZES}
      onPageSizeChange={onPerPage}
      page={page}
      hasPrevious={page > 1}
      hasNext={page < meta.last_page}
      onPrevious={() => { onPage(page - 1); }}
      onNext={() => { onPage(page + 1); }}
    />
  );
}
