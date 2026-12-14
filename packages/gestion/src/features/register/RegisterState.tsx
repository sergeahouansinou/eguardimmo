'use client';

import { Button, EmptyState, ListFooter } from '@eguardimmo/ui';
import { SearchX } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import type { ReactNode } from 'react';
import { ListLoading, LoadError } from '../locataires/kit/states';
import { PAGE_SIZES } from './model';
import type { RegisterMeta } from './model';

export interface RegisterStateProps {
  rows: number | undefined;
  isError: boolean;
  errorTitle: string;
  loadingLabel: string;
  filtered: boolean;
  onReset: () => void;
  empty: { icon: LucideIcon; title: string; description: string; action?: ReactNode };
  children: ReactNode;
}

export function RegisterState({ rows, isError, errorTitle, loadingLabel, filtered, onReset, empty, children }: RegisterStateProps) {
  if (isError) return <div className="p-4"><LoadError title={errorTitle} /></div>;
  if (rows === undefined) return <div className="p-4"><ListLoading label={loadingLabel} /></div>;
  if (rows > 0) return children;
  if (filtered) {
    return (
      <EmptyState icon={SearchX} title="Aucun résultat" description="Modifiez la recherche ou retirez des filtres pour élargir la liste.">
        <Button variant="secondary" onClick={onReset}>Réinitialiser les filtres</Button>
      </EmptyState>
    );
  }
  return (
    <EmptyState icon={empty.icon} title={empty.title} description={empty.description}>
      {empty.action}
    </EmptyState>
  );
}

export function RegisterFooter({ meta, shown, onPage, onPerPage }: { meta: RegisterMeta; shown: number; onPage: (page: number) => void; onPerPage: (perPage: number) => void }) {
  const first = (meta.page - 1) * meta.per_page + 1;
  return (
    <ListFooter
      summary={shown === 0 ? `Aucune ligne sur ${String(meta.total)}` : `Affichage de ${String(first)} à ${String(first + shown - 1)} sur ${String(meta.total)}`}
      pageSize={meta.per_page}
      pageSizes={PAGE_SIZES}
      onPageSizeChange={onPerPage}
      page={meta.page}
      hasPrevious={meta.page > 1}
      hasNext={meta.page < meta.last_page}
      onPrevious={() => { onPage(meta.page - 1); }}
      onNext={() => { onPage(meta.page + 1); }}
    />
  );
}
