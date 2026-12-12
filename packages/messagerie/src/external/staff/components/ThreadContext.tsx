import { staffKindCopy } from '../copy';
import type { StaffThreadSummary } from '../model';

export function StaffThreadContext({ thread, className }: { thread: StaffThreadSummary; className?: string }) {
  const copy = staffKindCopy[thread.kind];
  const link = thread.lease ?? thread.mandate;
  const linkLabel = thread.lease ? staffKindCopy.tenant.referenceLabel : staffKindCopy.owner.referenceLabel;
  return (
    <section aria-label="Contexte" className={`flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface p-3 ${className ?? ''}`.trim()}>
      <h2 className="text-body font-semibold text-fg">Contexte</h2>
      <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-1 text-body">
        <dt className="text-fg-subtle">{copy.counterpartBadge}</dt>
        <dd className="min-w-0 text-fg [overflow-wrap:anywhere]">{thread.party.name ?? 'Contact'}</dd>
        {link?.reference ? (
          <>
            <dt className="text-fg-subtle">{linkLabel}</dt>
            <dd className="min-w-0 text-fg [overflow-wrap:anywhere]">{link.reference}</dd>
          </>
        ) : null}
      </dl>
    </section>
  );
}
