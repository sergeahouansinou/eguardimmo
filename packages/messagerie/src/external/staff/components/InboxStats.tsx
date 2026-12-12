'use client';

import { Mail, TriangleAlert } from 'lucide-react';
import { StatCard } from '@eguardimmo/ui';
import { staffKindCopy } from '../copy';
import { STAFF_PAGE_SIZE } from '../model';
import type { StaffKind } from '../model';
import { useStaffThreads, useStaffUnread } from '../queries';

const UNKNOWN = '—';

export function StaffInboxStats({ kind }: { kind: StaffKind }) {
  const unread = useStaffUnread();
  const threads = useStaffThreads({ kind, tab: 'all', search: '', perPage: STAFF_PAGE_SIZE });
  const awaiting = threads.data?.pages[0]?.counts.awaiting;
  const unreadTotal = unread ? unread.tenant + unread.owner : null;
  const fromTenants = unread?.tenant ?? 0;
  return (
    <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
      <StatCard label="Messages non lus" value={unreadTotal ?? UNKNOWN} icon={Mail}>
        {fromTenants > 0 ? <span className="text-caption text-fg-subtle">{`dont ${String(fromTenants)} ${fromTenants > 1 ? 'locataires' : 'locataire'}`}</span> : null}
      </StatCard>
      <StatCard label="À répondre" value={awaiting ?? UNKNOWN} icon={TriangleAlert} tone={awaiting !== undefined && awaiting > 0 ? 'danger' : 'default'}>
        <span className="text-caption text-fg-subtle">{`parmi les ${staffKindCopy[kind].section.toLowerCase()}`}</span>
      </StatCard>
    </div>
  );
}
