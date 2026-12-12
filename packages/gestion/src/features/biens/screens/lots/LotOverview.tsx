'use client';

import { useToast } from '@eguardimmo/ui';
import { useMandat } from '../../environment';
import { WhenAvailable } from '../../FeatureGate';
import { PhotosPanel } from '../../components/PhotosPanel';
import { QueryBoundary, SkeletonCard } from '../../components/QueryState';
import { useBiensAction, useLot } from '../../queries';
import { DiagnosticsCard, EquipementsCard, LeaseCard, OccupationCard, SuiviCard } from './LotOverviewCards';
import { LotBrief } from './LotBrief';
import { LotMandatKpis } from './LotMandatKpis';

export function LotOverview({ id }: { id: string }) {
  const query = useLot(id);
  const mandat = useMandat();
  const toast = useToast();
  const addPhotos = useBiensAction((source, files: File[]) => source.addLotPhotos(id, files));
  const setCover = useBiensAction((source, photoId: string) => source.setLotPhotoCover(id, photoId));
  const removePhoto = useBiensAction((source, photoId: string) => source.deleteLotPhoto(id, photoId));
  return (
    <QueryBoundary query={query} errorTitle="La fiche n’a pas pu être chargée" skeleton={<SkeletonCard label="Chargement de la fiche" lines={6} />}>
      {(lot) =>
        lot === null ? null : (
          <>
            {mandat ? <LotMandatKpis id={id} /> : null}
            <div className="grid grid-cols-1 gap-4 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
              <WhenAvailable feature="lotPhotos">
                <PhotosPanel
                  photos={lot.photos}
                  count={lot.photoCount}
                  pending={addPhotos.isPending}
                  onAdd={async (files) => {
                    await addPhotos.mutateAsync(files);
                    toast.show({ tone: 'success', title: files.length > 1 ? `${String(files.length)} photos ajoutées` : 'Photo ajoutée' });
                  }}
                  onSetCover={async (photoId) => {
                    await setCover.mutateAsync(photoId);
                    toast.show({ tone: 'success', title: 'Photo de couverture définie' });
                  }}
                  onDelete={async (photoId) => {
                    await removePhoto.mutateAsync(photoId);
                    toast.show({ tone: 'success', title: 'Photo supprimée' });
                  }}
                />
              </WhenAvailable>
              <LotBrief lot={lot} />
              <OccupationCard id={id} />
              <LeaseCard id={id} />
            </div>
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">
              <WhenAvailable feature="diagnostics">
                <DiagnosticsCard id={id} />
              </WhenAvailable>
              <WhenAvailable feature="equipements">
                <EquipementsCard id={id} />
              </WhenAvailable>
              <SuiviCard id={id} />
            </div>
          </>
        )
      }
    </QueryBoundary>
  );
}
