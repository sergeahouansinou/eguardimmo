'use client';

import { Button, ExportButton, Icon, PageHeader } from '@eguardimmo/ui';
import { BellRing, Plus } from 'lucide-react';
import { useGestionNavigation } from '../kit/navigation';
import { links } from '../kit/links';
import { locatairesPaths } from '../paths';

export interface TenantsHeaderProps {
  count: number | undefined;
  canExport: boolean;
  onExport: () => void;
}

export function AddTenantButton() {
  const { Link } = useGestionNavigation();
  return (
    <Button asChild>
      <Link href={locatairesPaths.create}>
        <Icon icon={Plus} />
        Ajouter un locataire
      </Link>
    </Button>
  );
}

export function TenantsHeader({ count, canExport, onExport }: TenantsHeaderProps) {
  const { Link } = useGestionNavigation();
  return (
    <PageHeader
      Link={Link}
      breadcrumb={[{ label: 'Gestion' }, { label: 'Locataires' }]}
      title="Locataires"
      count={count}
      subtitle="Trouvez un locataire, son logement et sa dette en un coup d’œil."
      actions={
        <>
          <ExportButton disabled={!canExport} onExport={onExport} />
          <Button asChild variant="secondary">
            <Link href={links.arrears}>
              <Icon icon={BellRing} />
              Relancer les débiteurs
            </Link>
          </Button>
          <AddTenantButton />
        </>
      }
    />
  );
}
