import { Button, Icon } from '@eguardimmo/ui';
import { Send } from 'lucide-react';
import { ActionMenu, LinkButton, useGestionNavigation } from '../../locataires/kit';
import type { ActionItem } from '../../locataires/kit';
import { links } from '../../locataires/kit/links';
import type { InterventionDetail, Quote } from '../model';
import { useRowAction } from './rowActions';

function WriteToTenant({ intervention }: { intervention: InterventionDetail }) {
  const { writeToTenant } = useGestionNavigation();
  const { reporter, leaseId, unit } = intervention;
  if (reporter === null) return null;
  if (!writeToTenant) return <LinkButton href={links.newMessage(reporter.id)} icon={Send}>Écrire au locataire</LinkButton>;
  const lease = leaseId === null ? null : { id: leaseId, label: unit ? `Bail ${unit.reference}` : 'Bail' };
  return writeToTenant({ partyId: reporter.id, partyName: reporter.name ?? 'Locataire', leases: lease ? [lease] : [], ...(lease ? { defaultLeaseId: lease.id } : {}) });
}

function SubmitQuote({ interventionId, quote }: { interventionId: string; quote: Quote }) {
  const run = useRowAction();
  return (
    <Button variant="primary" onClick={() => { run('Devis soumis au mandant', (source) => source.submitQuote(interventionId, quote.id)); }}>
      <Icon icon={Send} />
      Soumettre le devis
    </Button>
  );
}

export function HeaderActions({ intervention, menu, quote }: { intervention: InterventionDetail; menu: readonly ActionItem[]; quote: Quote | null }) {
  return (
    <>
      <WriteToTenant intervention={intervention} />
      {quote ? <SubmitQuote interventionId={intervention.id} quote={quote} /> : null}
      {menu.length > 0 ? <ActionMenu label="Actions sur l’intervention" items={menu} /> : null}
    </>
  );
}
