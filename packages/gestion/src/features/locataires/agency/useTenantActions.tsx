'use client';

import { ConfirmDialog } from '@eguardimmo/ui';
import { Archive, ArchiveRestore, BookOpen, CalendarPlus, FilePlus, FileText, MessageSquare, Pencil, ShieldCheck, Wallet } from 'lucide-react';
import { useState } from 'react';
import type { ReactNode } from 'react';
import { useRemindLease } from '../../tenantRequests/insurance/hooks';
import { useTenantRequestsPermissions } from '../../tenantRequests/shared/access';
import { useArchiveTenant } from '../hooks';
import type { ActionItem } from '../kit/ActionMenu';
import { links } from '../kit/links';
import { useGestionNavigation } from '../kit/navigation';
import { errorMessage, useNotify } from '../kit/notify';
import { locatairesPaths } from '../paths';
import type { TenantRow } from './api/schemas';

export type ActionSubject = Pick<TenantRow, 'id' | 'display_name' | 'is_archived' | 'debt' | 'insurance' | 'lease'>;

export const lacksInsurance = (row: Pick<TenantRow, 'insurance'>): boolean => row.insurance?.state === 'missing' || row.insurance?.state === 'expired';

export function useTenantActions(): { actionsFor: (row: ActionSubject, options?: { sheet?: boolean; message?: boolean }) => ActionItem[]; dialogs: ReactNode } {
  const { push } = useGestionNavigation();
  const notify = useNotify();
  const archive = useArchiveTenant();
  const remindLease = useRemindLease();
  const canRemindInsurance = useTenantRequestsPermissions().manage;
  const [archiving, setArchiving] = useState<ActionSubject | null>(null);

  const run = async (task: () => Promise<unknown>, title: string, description: string) => {
    try {
      await task();
      notify({ title, description });
    } catch (error) {
      notify({ tone: 'danger', title: 'Action impossible', description: errorMessage(error) });
    }
  };

  const actionsFor = (row: ActionSubject, { sheet = true, message = true }: { sheet?: boolean; message?: boolean } = {}): ActionItem[] => {
    const lease = row.lease;
    return [
      { id: 'edit', label: 'Modifier', icon: Pencil, onSelect: () => { push(locatairesPaths.edit(row.id)); } },
      ...(sheet ? [{ id: 'sheet', label: 'Fiche locataire', icon: BookOpen, onSelect: () => { push(locatairesPaths.detail(row.id)); } }] : []),
      ...(message ? [{ id: 'message', label: 'Envoyer un message', icon: MessageSquare, onSelect: () => { push(links.newMessage(row.id)); } }] : []),
      { id: 'lease', label: 'Créer un bail', icon: FilePlus, onSelect: () => { push(links.newLease({ locataire: row.id })); } },
      { id: 'appointment', label: 'Prendre rendez-vous', icon: CalendarPlus, onSelect: () => { push(links.agenda); } },
      { id: 'letter', label: 'Générer un courrier', icon: FileText, onSelect: () => { push(links.newCourrier({ locataire: row.id })); } },
      ...(row.debt
        ? [{ id: 'arrears-letter', label: 'Relancer par courrier', icon: Wallet, onSelect: () => { push(links.newCourrier({ modele: 'relance-de-loyer-impaye', locataire: row.id })); } }]
        : []),
      ...(canRemindInsurance && lease && lacksInsurance(row)
        ? [{ id: 'insurance', label: 'Réclamer l’attestation', icon: ShieldCheck, onSelect: () => { void run(() => remindLease.mutateAsync(lease.id), 'Demande envoyée', `Attestation d’assurance réclamée à ${row.display_name}.`); } }]
        : []),
      row.is_archived
        ? { id: 'restore', label: 'Restaurer', icon: ArchiveRestore, separatorBefore: true, onSelect: () => { void run(() => archive.mutateAsync({ id: row.id, archived: false }), 'Locataire restauré', row.display_name); } }
        : { id: 'archive', label: 'Archiver', icon: Archive, separatorBefore: true, onSelect: () => { setArchiving(row); } },
    ];
  };

  const dialogs = (
    <ConfirmDialog
      open={archiving !== null}
      onOpenChange={(open) => { if (!open) setArchiving(null); }}
      title="Archiver ce locataire ?"
      description={archiving ? `${archiving.display_name} ne sera plus proposé dans les listes actives. Son historique est conservé.` : ''}
      confirmLabel="Archiver"
      onConfirm={() => {
        if (!archiving) return;
        const row = archiving;
        setArchiving(null);
        void run(() => archive.mutateAsync({ id: row.id, archived: true }), 'Locataire archivé', `${row.display_name} reste consultable dans l’onglet Anciens locataires.`);
      }}
    />
  );

  return { actionsFor, dialogs };
}
