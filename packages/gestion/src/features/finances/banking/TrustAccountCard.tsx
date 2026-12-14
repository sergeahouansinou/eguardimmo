'use client';

import { Badge, Card, CardTitle } from '@eguardimmo/ui';
import type { ReactNode } from 'react';
import { useAccounts, useBankingPermissions } from './hooks';
import { bankingPaths } from './paths';
import { useGestionNavigation } from '../../locataires/kit';

const date = new Intl.DateTimeFormat('fr-FR', { day: '2-digit', month: '2-digit', year: 'numeric', timeZone: 'UTC' });

function Fact({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div className="flex flex-wrap items-center justify-between gap-2 border-b border-line py-2 last:border-b-0">
      <dt className="text-body text-fg-muted">{label}</dt>
      <dd className="flex min-w-0 flex-wrap items-center gap-2 text-body font-medium text-fg">{children}</dd>
    </div>
  );
}

function TrustAccounts() {
  const query = useAccounts();
  if (query.isError) return <p className="text-body text-fg-muted">Le compte des mandants n’est pas vérifiable pour le moment.</p>;
  if (query.data === undefined) return <p role="status" className="text-body text-fg-muted">Chargement du compte des mandants…</p>;
  const accounts = query.data.filter((account) => account.ledgerRole === 'trust_bank' && account.status === 'active');
  if (accounts.length === 0) return <p className="text-body text-fg-muted">Aucun compte des mandants n’est enregistré.</p>;
  return accounts.map((account) => (
    <dl key={account.id} className="min-w-0">
      <Fact label={account.identifierKind === 'iban' ? 'IBAN' : 'Numéro de compte'}>{`•••• ${account.last4}`}</Fact>
      <Fact label="Banque">{account.bankName ?? 'Non renseignée'}</Fact>
      <Fact label="Titulaire">{account.holderName}</Fact>
      <Fact label="Dernier rapprochement">
        {account.lastReconciledOn === null ? (
          'Aucun rapprochement validé'
        ) : (
          <>
            {date.format(new Date(account.lastReconciledOn))}
            <Badge tone="success">Conforme</Badge>
          </>
        )}
      </Fact>
    </dl>
  ));
}

export function TrustAccountCard() {
  const permissions = useBankingPermissions();
  const { Link } = useGestionNavigation();
  return (
    <Card role="region" aria-labelledby="compte-mandants" className="gap-2 p-4">
      <CardTitle as="h2" id="compte-mandants">
        Compte des mandants
      </CardTitle>
      {permissions.available ? (
        <>
          <TrustAccounts />
          <Link href={bankingPaths.accounts} className="inline-flex min-h-6 items-center self-start text-body font-medium text-action-on-subtle underline">
            {permissions.manageAccounts ? 'Modifier le compte' : 'Consulter les comptes bancaires'}
          </Link>
        </>
      ) : (
        <p className="text-body text-fg-muted">La banque est réservée au titulaire, aux administrateurs et au comptable.</p>
      )}
    </Card>
  );
}
