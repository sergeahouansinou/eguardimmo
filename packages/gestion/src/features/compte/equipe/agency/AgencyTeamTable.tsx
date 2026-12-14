'use client';

import {
  Avatar,
  Badge,
  EntityCell,
  IconButton,
  Menu,
  MenuContent,
  MenuItem,
  MenuTrigger,
  SortHeaderCell,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeaderCell,
  TableRow,
} from '@eguardimmo/ui';
import { Ellipsis } from 'lucide-react';
import type { ReactNode } from 'react';
import { useReferenceDay } from '../../../outils/kit';
import { RowMenu, StatusBadge, TwoFactor } from '../MemberTable';
import type { MemberAction } from '../MemberTable';
import { fullName } from '../rules';
import { ROLE_LABELS } from '../schemas';
import type { Member } from '../schemas';
import { connectionLabel, portfolioLabel } from './criteria';

export const TEAM_COLUMNS: readonly { value: string; label: string; locked?: boolean }[] = [
  { value: 'member', label: 'Collaborateur', locked: true },
  { value: 'role', label: 'Rôle' },
  { value: 'portfolio', label: 'Portefeuille' },
  { value: 'twoFactor', label: 'Double auth.' },
  { value: 'lastLogin', label: 'Dernière connexion' },
  { value: 'status', label: 'État' },
];

export interface AgencyTeamTableProps {
  navigate: (path: string) => void;
  rows: readonly Member[];
  members: readonly Member[];
  visible: readonly string[];
  sort: 'asc' | 'desc' | null;
  onSort: () => void;
  onAction: (action: MemberAction, member: Member) => void;
}

function OwnerMenu({ navigate, member }: { navigate: (path: string) => void; member: Member }) {
  return (
    <Menu>
      <MenuTrigger asChild>
        <IconButton label={`Plus d'actions pour ${fullName(member)}`} icon={Ellipsis} />
      </MenuTrigger>
      <MenuContent aria-label="Actions de la ligne">
        <MenuItem onSelect={() => { navigate('/compte'); }}>Mon profil</MenuItem>
      </MenuContent>
    </Menu>
  );
}

export function AgencyTeamTable({ navigate, rows, members, visible, sort, onSort, onAction }: AgencyTeamTableProps) {
  const today = useReferenceDay();
  const columns = TEAM_COLUMNS.filter((column) => column.locked === true || visible.includes(column.value));

  const cell = (member: Member, column: string): ReactNode => {
    if (column === 'member') {
      return (
        <EntityCell
          media={<Avatar size="md" initials={`${member.firstName.slice(0, 1)}${member.lastName.slice(0, 1)}`} />}
          title={
            <>
              {fullName(member)}
              {member.self ? <span className="text-caption font-normal text-fg-subtle"> (vous)</span> : null}
            </>
          }
          subtitle={member.email}
        />
      );
    }
    if (column === 'role') return <Badge tone={member.role === 'titulaire' || member.role === 'administrateur' ? 'info' : 'neutral'}>{ROLE_LABELS[member.role]}</Badge>;
    if (column === 'portfolio') return portfolioLabel(member);
    if (column === 'twoFactor') return <TwoFactor member={member} />;
    if (column === 'lastLogin') return connectionLabel(member, today);
    return <StatusBadge status={member.status} />;
  };

  return (
    <Table density="list" scrollLabel="Membres de l'équipe" aria-label="Membres de l'équipe">
      <TableHead>
        <TableRow>
          {columns.map((column) =>
            column.value === 'member' ? (
              <SortHeaderCell key={column.value} sort={sort} onSort={onSort}>
                {column.label}
              </SortHeaderCell>
            ) : (
              <TableHeaderCell key={column.value}>{column.label}</TableHeaderCell>
            ),
          )}
          <TableHeaderCell numeric>
            <span className="sr-only">Actions</span>
          </TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((member) => (
          <TableRow key={member.id}>
            {columns.map((column) => (
              <TableCell key={column.value}>{cell(member, column.value)}</TableCell>
            ))}
            <TableCell numeric>
              {member.role === 'titulaire' ? (
                member.self ? <OwnerMenu navigate={navigate} member={member} /> : null
              ) : (
                <RowMenu member={member} members={members} onAction={onAction} withReactivate />
              )}
            </TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
