import { Archive, CreditCard, FilePlus, FileText, Home, Pencil, ScrollText } from 'lucide-react';
import type { ActionItem } from '../components/RowActions';
import { biensPaths, externalPaths } from '../paths';
import type { PortfolioRow } from './api/schemas';

export const paymentHref = (leaseId: string): string => `${externalPaths.collectRent}?bail=${encodeURIComponent(leaseId)}`;
export const mandateHref = (mandateId: string): string => `/mandats/${mandateId}`;

export function rowMenu(row: PortfolioRow, onArchive: () => void): ActionItem[] {
  const id = row.unit.id;
  return [
    { id: 'open', label: 'Fiche du bien', icon: Home, href: biensPaths.lot(id) },
    { id: 'edit', label: 'Modifier le lot', icon: Pencil, href: biensPaths.editLot(id) },
    ...(row.lease
      ? [
          { id: 'lease', label: 'Voir le bail', icon: FileText, href: externalPaths.lease(row.lease.id) },
          { id: 'payment', label: 'Enregistrer un paiement', icon: CreditCard, href: paymentHref(row.lease.id) },
        ]
      : [{ id: 'new-lease', label: 'Créer un bail', icon: FilePlus, href: externalPaths.newLease(id) }]),
    ...(row.mandate ? [{ id: 'mandate', label: 'Voir le mandat', icon: ScrollText, href: mandateHref(row.mandate.id) }] : []),
    { id: 'archive', label: 'Archiver', icon: Archive, separatorBefore: true, onSelect: onArchive },
  ];
}
