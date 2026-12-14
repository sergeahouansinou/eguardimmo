'use client';

import { Button } from '@eguardimmo/ui';
import { Fragment } from 'react';
import { useCertificates } from '../../conformite/hooks';
import { useContactsOfProperty } from '../../directory/hooks';
import { useBiensEnvironment } from '../environment';
import { formatDate } from '../lib/dates';
import { heatingSummary } from '../lib/heating';
import { biensPaths } from '../paths';
import type { PortfolioUnit } from './api/schemas';
import { addressLine, unitSummary } from './format';
import { SectionCard } from './SectionCard';

const UNKNOWN = 'Non renseigné';
const UNVERIFIABLE = 'Non vérifiable';
const PENDING = '…';

function floorLabel(unit: PortfolioUnit['unit']): string {
  const { floor } = unit;
  const floors = unit.characteristics.building_floors;
  const elevator = unit.characteristics.has_elevator;
  const level = floor === null ? UNKNOWN : floor === 0 ? 'Rez-de-chaussée' : floor < 0 ? `Sous-sol ${String(-floor)}` : floor === 1 ? '1er' : `${String(floor)}e`;
  const height = floor !== null && typeof floors === 'number' ? ` sur ${String(floors)}` : '';
  const lift = elevator === true ? ', ascenseur' : elevator === false ? ', sans ascenseur' : '';
  return `${level}${height}${lift}`;
}

function useEnergyCertificate(unitId: string): string {
  const query = useCertificates({ subject: { type: 'unit', id: unitId }, perPage: 100 });
  if (query.isError) return UNVERIFIABLE;
  if (query.data === undefined) return PENDING;
  const found = query.data.items.find((item) => item.type.semanticKey === 'energy_performance' && item.replacedById === null);
  if (!found) return query.data.nextCursor === null ? UNKNOWN : UNVERIFIABLE;
  const energy = found.values.energy_class;
  const grade = typeof energy === 'string' ? energy : 'Classe non renseignée';
  if (found.expiresOn === null) return grade;
  return found.state === 'expired' ? `${grade}, expiré le ${formatDate(found.expiresOn)}` : `${grade}, valable jusqu’au ${formatDate(found.expiresOn)}`;
}

function useSyndic(propertyId: string, unitId: string): string {
  const query = useContactsOfProperty(propertyId, null, null);
  if (query.isError) return UNVERIFIABLE;
  if (query.data === undefined) return PENDING;
  const links = query.data.items.filter((link) => link.category?.semanticKey === 'syndic');
  const found = links.find((link) => link.unitId === unitId) ?? links.find((link) => link.unitId === null);
  if (found) return found.party.displayName;
  return query.data.nextCursor === null ? UNKNOWN : UNVERIFIABLE;
}

function Facts({ rows }: { rows: readonly (readonly [string, string])[] }) {
  return (
    <dl className="m-0 grid min-w-0 grid-cols-[90px_minmax(0,1fr)] content-start gap-x-3 gap-y-1.5 text-body text-fg-muted">
      {rows.map(([term, value]) => (
        <Fragment key={term}>
          <dt className="text-fg-subtle">{term}</dt>
          <dd className="m-0 [overflow-wrap:anywhere] text-fg tabular-nums">{value}</dd>
        </Fragment>
      ))}
    </dl>
  );
}

export function UnitCharacteristics({ detail }: { detail: PortfolioUnit }) {
  const { Link } = useBiensEnvironment();
  const { unit, mandate } = detail;
  const energy = useEnergyCertificate(unit.id);
  const syndic = useSyndic(unit.property.id, unit.id);
  return (
    <SectionCard
      title="Caractéristiques"
      action={
        <Button variant="link" size="sm" asChild>
          <Link href={biensPaths.editLot(unit.id)} aria-label="Modifier les caractéristiques">
            Modifier
          </Link>
        </Button>
      }
    >
      <div className="grid grid-cols-1 gap-x-6 gap-y-1.5 sm:grid-cols-2">
        <Facts
          rows={[
            ['Type', unitSummary(detail)],
            ['Étage', floorLabel(unit)],
            ['Adresse', addressLine(detail)],
            ['Mandant', mandate?.mandant.display_name ?? 'Sans mandat'],
            ['Mandat', mandate?.reference ?? 'Sans mandat'],
          ]}
        />
        <Facts
          rows={[
            ['DPE', energy],
            ['Chauffage', heatingSummary(unit.characteristics.heating_mode, unit.characteristics.heating_energy) ?? UNKNOWN],
            ['Syndic', syndic],
          ]}
        />
      </div>
    </SectionCard>
  );
}
