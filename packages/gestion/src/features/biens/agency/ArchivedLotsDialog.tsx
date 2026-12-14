'use client';

import { Button, Dialog, DialogContent } from '@eguardimmo/ui';
import { QueryBoundary, SkeletonRows } from '../components/QueryState';
import { useBiensEnvironment } from '../environment';
import { useCommand } from '../hooks/useCommand';
import { biensPaths } from '../paths';
import { useLots } from '../queries';

function ArchivedLots() {
  const { Link } = useBiensEnvironment();
  const lots = useLots();
  const restore = useCommand((source, id: string) => source.setLotsArchived([id], false), { success: () => 'Bien restauré' });
  return (
    <QueryBoundary query={lots} errorTitle="Les lots archivés n’ont pas pu être chargés" skeleton={<SkeletonRows rows={3} label="Chargement des lots archivés" />}>
      {(data) => {
        const archived = data.items.filter((lot) => lot.archived);
        if (archived.length === 0) return <p className="text-body text-fg-muted">Aucun lot archivé.</p>;
        return (
          <ul className="flex flex-col divide-y divide-line">
            {archived.map((lot) => (
              <li key={lot.id} className="flex flex-wrap items-center justify-between gap-2 py-2">
                <Link href={biensPaths.lot(lot.id)} className="min-w-0 text-body font-medium text-fg hover:underline">
                  {`${lot.name}, ${lot.immeubleName}`}
                </Link>
                <Button variant="secondary" size="sm" disabled={restore.isPending} aria-label={`Restaurer ${lot.name}`} onClick={() => { restore.execute(lot.id); }}>
                  Restaurer
                </Button>
              </li>
            ))}
          </ul>
        );
      }}
    </QueryBoundary>
  );
}

export function ArchivedLotsDialog({ open, onOpenChange }: { open: boolean; onOpenChange: (open: boolean) => void }) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent title="Lots archivés" description="Un lot archivé sort de la liste des biens ; vous pouvez le restaurer." className="max-h-[85vh]">
        <div className="min-h-0 overflow-y-auto p-4">
          <ArchivedLots />
        </div>
      </DialogContent>
    </Dialog>
  );
}
