'use client';

import { CreditCard, FilePenLine, Pencil, Wrench } from 'lucide-react';
import { Badge, Button, Icon } from '@eguardimmo/ui';
import type { ReactNode } from 'react';
import { FicheSkeleton } from '../../components/FicheHeader';
import { FicheTabs } from '../../components/FicheTabs';
import { NotFoundPanel } from '../../components/NotFoundPanel';
import { PageHeader } from '../../components/PageHeader';
import { ErrorPanel } from '../../components/QueryState';
import { useBiensEnvironment, useMandat } from '../../environment';
import { leaseIdOf } from '../../lib/leases';
import { LOT_TABS, biensPaths, externalPaths } from '../../paths';
import { useLot, useLotLease } from '../../queries';

export function LotFiche({ id, children }: { id: string; children: ReactNode }) {
  const { Link } = useBiensEnvironment();
  const query = useLot(id);
  const lease = useLotLease(id);
  const mandat = useMandat();
  if (query.isError) return <ErrorPanel title="La fiche du lot n’a pas pu être chargée" onRetry={query.refetch} />;
  if (query.data === undefined) return <FicheSkeleton label="Chargement de la fiche du lot" />;
  const lot = query.data;
  const tabs = mandat ? LOT_TABS.map((tab) => (tab.id === '' ? { ...tab, label: 'Résumé' } : tab)) : LOT_TABS;
  const leaseData = lease.data ?? null;
  const leaseId = leaseData ? leaseIdOf(leaseData.leaseHref) : null;
  if (lot === null) return <NotFoundPanel title="Ce lot est introuvable" backHref={biensPaths.lots} backLabel="Retour aux biens" />;
  return (
    <>
      <PageHeader
        crumbs={[
          { label: 'Accueil', href: '/' },
          { label: 'Biens', href: biensPaths.lots },
          { label: lot.lot.immeubleName, href: biensPaths.immeuble(lot.lot.immeubleId) },
          { label: lot.lot.name },
        ]}
        title={lot.lot.name}
        badges={lot.badges.map((badge) => (
          <Badge key={badge.label} tone={badge.tone}>
            {badge.label}
          </Badge>
        ))}
        subtitle={lot.subtitle}
        actions={
          <>
            {mandat?.writeToTenant && leaseData && leaseId !== null
              ? mandat.writeToTenant({
                  partyId: leaseData.tenant.id,
                  partyName: leaseData.tenant.name,
                  leases: [{ id: leaseId, label: `Bail ${lot.lot.name}` }],
                  defaultLeaseId: leaseId,
                })
              : null}
            {mandat && lot.lot.tenant ? (
              <Button variant="secondary" asChild>
                <Link href={externalPaths.collectRent}>
                  <Icon icon={CreditCard} />
                  Enregistrer un paiement
                </Link>
              </Button>
            ) : null}
            <Button variant="secondary" asChild>
              <Link href={lot.lot.tenant ? (lease.data?.leaseHref ?? externalPaths.leases) : externalPaths.newLease(lot.lot.id)}>
                {lot.lot.tenant ? <Icon icon={FilePenLine} /> : null}
                {lot.lot.tenant ? 'Voir le bail' : 'Créer un bail'}
              </Link>
            </Button>
            <Button variant="secondary" asChild>
              <Link href={externalPaths.newIntervention}>
                <Icon icon={Wrench} />
                Créer une intervention
              </Link>
            </Button>
            <Button asChild>
              <Link href={biensPaths.editLot(id)}>
                <Icon icon={Pencil} />
                Modifier le lot
              </Link>
            </Button>
          </>
        }
      />
      <FicheTabs
        label={`Sections du lot ${lot.lot.name}`}
        basePath={biensPaths.lot(id)}
        tabs={tabs}
        counts={{
          ...(lot.counts.diagnostics === null ? {} : { diagnostics: lot.counts.diagnostics }),
          ...(lot.counts.locations === null ? {} : { locations: lot.counts.locations }),
          ...(lot.counts.equipements === null ? {} : { equipements: lot.counts.equipements }),
          ...(lot.counts.documents === null ? {} : { documents: lot.counts.documents }),
        }}
      >
        {children}
      </FicheTabs>
    </>
  );
}
