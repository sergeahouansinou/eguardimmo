'use client';

import { SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { Download, Eye, RefreshCw } from 'lucide-react';
import type { Currency } from '../../../format/money';
import { useGestionNavigation } from '../../locataires/kit';
import { ActionMenu } from '../../locataires/kit/ActionMenu';
import type { ActionItem } from '../../locataires/kit/ActionMenu';
import { todayIso } from '../../locataires/kit/dates';
import { canRenew } from '../CertificateActions';
import { expiryText } from '../labels';
import type { Certificate } from '../model';
import { conformitePaths } from '../paths';
import { StateBadge } from '../StateBadge';
import { guaranteedAmount, timeLeft } from './format';

export interface CertificatesTableProps {
  rows: readonly Certificate[];
  currency: Currency | undefined;
  subjectLabel: (certificate: Certificate) => string;
  sort: 'asc' | 'desc' | null;
  onSort: (() => void) | null;
  canWrite: boolean;
  onDownload: (certificate: Certificate) => void;
  onRenew: (certificate: Certificate) => void;
}

export function CertificatesTable({ rows, currency, subjectLabel, sort, onSort, canWrite, onDownload, onRenew }: CertificatesTableProps) {
  const { Link, push } = useGestionNavigation();
  const today = todayIso();
  const secondary = (certificate: Certificate): string => {
    const amount = guaranteedAmount(certificate, currency);
    if (amount !== null) return `Montant garanti : ${amount}`;
    return certificate.issuerName ?? subjectLabel(certificate);
  };
  const actions = (certificate: Certificate): ActionItem[] => [
    { id: 'view', label: 'Voir la pièce', icon: Eye, onSelect: () => { push(conformitePaths.certificate(certificate.id)); } },
    ...(certificate.storedFileId === null ? [] : [{ id: 'download', label: 'Télécharger', icon: Download, onSelect: () => { onDownload(certificate); } }]),
    ...(canWrite && canRenew(certificate) ? [{ id: 'renew', label: 'Renouveler', icon: RefreshCw, onSelect: () => { onRenew(certificate); } }] : []),
  ];
  return (
    <Table density="list" scrollLabel="Pièces de conformité" aria-label="Pièces de conformité">
      <TableHead>
        <TableRow>
          {onSort ? <SortHeaderCell sort={sort} onSort={onSort}>Pièce</SortHeaderCell> : <TableHeaderCell>Pièce</TableHeaderCell>}
          <TableHeaderCell>Référence</TableHeaderCell>
          <TableHeaderCell>Échéance</TableHeaderCell>
          <TableHeaderCell>Reste</TableHeaderCell>
          <TableHeaderCell>État</TableHeaderCell>
          <TableHeaderCell numeric><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((certificate) => (
          <TableRow key={certificate.id}>
            <TableCell strong>
              <span className="flex min-w-0 flex-col">
                <Link href={conformitePaths.certificate(certificate.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{certificate.type.label}</Link>
                <span className="text-caption font-normal text-fg-subtle">{secondary(certificate)}</span>
              </span>
            </TableCell>
            <TableCell>{certificate.reference ?? '—'}</TableCell>
            <TableCell>{expiryText(certificate.expiresOn)}</TableCell>
            <TableCell>{timeLeft(certificate.expiresOn, today)}</TableCell>
            <TableCell>
              <span className="flex flex-wrap items-center gap-1">
                <StateBadge state={certificate.state} />
                {certificate.replacedById !== null ? <span className="text-caption text-fg-subtle">Remplacée</span> : null}
              </span>
            </TableCell>
            <TableCell numeric>
              <ActionMenu label={`Plus d’actions, ${certificate.type.label}${certificate.reference ? ` ${certificate.reference}` : ''}`} items={actions(certificate)} />
            </TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
