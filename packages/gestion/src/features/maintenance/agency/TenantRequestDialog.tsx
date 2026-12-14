'use client';

import { Button, Dialog, DialogContent } from '@eguardimmo/ui';
import { ListLoading, LoadError, NoRows } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { useInterventions } from '../hooks';
import type { Intervention } from '../model';

export function TenantRequestDialog({ open, onClose, onPick }: { open: boolean; onClose: () => void; onPick: (request: Intervention) => void }) {
  return (
    <Dialog open={open} onOpenChange={(next) => { if (!next) onClose(); }}>
      <DialogContent title="Reprendre une demande du locataire" description="Les demandes signalées par les locataires, pas encore qualifiées." className="max-w-[560px]">
        {open ? <Requests onPick={onPick} /> : null}
      </DialogContent>
    </Dialog>
  );
}

function Requests({ onPick }: { onPick: (request: Intervention) => void }) {
  const requests = useInterventions({ origin: 'tenant', status: 'reported', page: 1, perPage: 50 });
  if (requests.isError) return <div className="p-4"><LoadError title={requests.error?.message ?? 'Les demandes n’ont pas pu être chargées'} /></div>;
  if (requests.data === undefined) return <div className="p-4"><ListLoading label="Chargement des demandes" /></div>;
  if (requests.data.items.length === 0) return <div className="p-4"><NoRows>Aucune demande de locataire en attente.</NoRows></div>;
  return (
    <ul className="flex max-h-[60vh] flex-col overflow-y-auto p-4">
      {requests.data.items.map((request) => (
        <li key={request.id} className="flex items-center justify-between gap-3 border-t border-line py-2 first:border-t-0">
          <span className="flex min-w-0 flex-col">
            <b className="text-body-strong text-fg [overflow-wrap:anywhere]">{request.title}</b>
            <span className="text-caption text-fg-subtle">{[request.unit?.reference, request.reporter?.name, formatDateFr(request.reportedOn)].filter(Boolean).join(' · ')}</span>
          </span>
          <Button variant="secondary" size="sm" aria-label={`Reprendre la demande ${request.title}`} onClick={() => { onPick(request); }}>Reprendre</Button>
        </li>
      ))}
    </ul>
  );
}
