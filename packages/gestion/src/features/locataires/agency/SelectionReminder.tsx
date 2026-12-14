'use client';

import { Button } from '@eguardimmo/ui';
import { useState } from 'react';
import { useAgedBalance } from '../../finances/recovery/hooks';
import { ReminderDialog } from '../../finances/recovery/ReminderDialog';
import type { ReminderTarget } from '../../finances/recovery/ReminderDialog';

export function SelectionReminder({ partyIds, onSent }: { partyIds: readonly string[]; onSent: () => void }) {
  const balance = useAgedBalance();
  const [targets, setTargets] = useState<ReminderTarget[] | null>(null);
  const data = balance.data;
  const chosen: ReminderTarget[] = (data?.rows ?? [])
    .filter((row) => partyIds.includes(row.partyId))
    .map((row) => ({
      leaseId: row.leaseId,
      partyId: row.partyId,
      name: row.name ?? 'Locataire',
      leaseReference: row.leaseReference,
      hasAccount: row.hasAccount,
      remindedToday: row.reminders.lastOn === data?.asOf,
    }));

  if (balance.isError) return null;
  return (
    <>
      <Button variant="nav" size="sm" disabled={chosen.length === 0} onClick={() => { setTargets(chosen); }}>
        Relancer
      </Button>
      <ReminderDialog targets={targets} onClose={() => { setTargets(null); }} onSent={onSent} />
    </>
  );
}
