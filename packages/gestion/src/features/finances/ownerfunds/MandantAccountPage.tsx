'use client';

import { Alert, Badge, Button, Card, Icon, IconButton, KpiCard, KpiGrid, Menu, MenuContent, MenuItem, MenuTrigger, PageHeader } from '@eguardimmo/ui';
import { Download, Landmark, MoreHorizontal, ShieldAlert } from 'lucide-react';
import { useState } from 'react';
import { FeesTable } from './FeesTable';
import { HoldsCard } from './HoldsCard';
import { PlaceHoldDialog } from './PlaceHoldDialog';
import { OwnerFundsApiError } from './api/ownerFundsErrors';
import { useBatch, useBatches, useMandantAccount, useOwnerFundsPermissions, usePartyNames } from './hooks';
import { exclusionLabel, moneyText, plural } from './labels';
import { ownerFundsPaths } from './paths';
import { ActionError, OwnerFundsGate } from './parts';
import { basisText, dashMoney, legalText, taxText } from './overview/format';
import { useFeesOverview, useManagementReportPdf, usePayoutDetail } from './overview/hooks';
import { currentMonth, lowerMonth } from './overview/months';
import { BeneficiaryCard, CalculationCard, PreviousPayoutsCard, UnitLinesCard } from './overview/PayoutDetailCards';
import type { FeesOverview, PayoutDetail } from './overview/schemas';
import { safeFilename, saveBlob } from '../rent/download';
import { LedgerLines, ListLoading, LoadError, NotFoundPanel, useGestionNavigation } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';

export function MandantAccountPage({ id }: { id: string }) {
  return (
    <OwnerFundsGate>
      <MandantAccountContent id={id} />
    </OwnerFundsGate>
  );
}

const headerSubtitle = (detail: PayoutDetail): string =>
  [
    legalText(detail.mandant),
    `${detail.mandates.length > 1 ? 'Mandats' : 'Mandat'} ${detail.mandates.map((mandate) => mandate.reference).join(', ')}`,
    `Loyers de ${lowerMonth(detail.month)} ${detail.month.slice(0, 4)}`,
    plural(detail.unit_count, 'lot', 'lots'),
  ].join(' · ');

function rateOf(fees: FeesOverview | undefined, mandantId: string): string | null {
  const rates = new Set(fees?.rows.filter((row) => row.mandant.id === mandantId).map((row) => (row.term?.basis_points == null ? '' : `${basisText(row.term.basis_points)} ${row.term.tax_mode === 'incl_tax' ? 'TTC' : 'HT'}`)));
  const [only] = rates;
  return rates.size === 1 && only ? only : null;
}

function MandantAccountContent({ id }: { id: string }) {
  const { Link } = useGestionNavigation();
  const permissions = useOwnerFundsPermissions();
  const account = useMandantAccount(id);
  const names = usePartyNames([id]);
  const name = names(id);
  const month = currentMonth();
  const detailQuery = usePayoutDetail(id, month);
  const fees = useFeesOverview({ month });
  const pdf = useManagementReportPdf();
  const [holding, setHolding] = useState(false);
  const [failure, setFailure] = useState<unknown>(null);
  const batches = useBatches(null);
  const draftId = batches.data?.items.find((batch) => batch.status === 'draft')?.id ?? '';
  const draft = useBatch(draftId, draftId !== '');
  const draftItem = draft.data?.items?.find((item) => item.mandantId === id);
  const draftLabel = draftItem?.status === 'included' ? 'Voir le lot en préparation' : draftItem?.status === 'excluded' && draftItem.exclusionReason === 'manual' ? 'Inclure dans le lot' : null;

  if (account.isError) {
    if (account.error instanceof OwnerFundsApiError && account.error.kind === 'not_found') {
      return <NotFoundPanel title="Mandant introuvable" description="Ce mandant n’existe pas dans votre organisation." backHref={ownerFundsPaths.payouts} backLabel="Retour aux reversements" />;
    }
    return <LoadError title={account.error?.message ?? 'Le compte du mandant n’a pas pu être chargé'} />;
  }

  const data = account.data;
  const detail = detailQuery.data;
  const rate = rateOf(fees.data, id);

  const download = async (reportId: string, number: string | null) => {
    setFailure(null);
    try {
      saveBlob(await pdf.mutateAsync(reportId), safeFilename(`Decompte-${number ?? reportId}`));
    } catch (error) {
      setFailure(error);
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Reversements', href: ownerFundsPaths.payouts }, { label: name }]}
        title={
          <>
            {`Reversement, ${name}`}
            {data?.fullHold ? <Badge tone="warning">Blocage total</Badge> : null}
            {detail?.scheduled_on && data && data.netPayable.amount > 0 ? <Badge tone="info">{`À reverser le ${formatDateFr(detail.scheduled_on)}`}</Badge> : null}
          </>
        }
        subtitle={detail ? headerSubtitle(detail) : 'Fonds détenus pour ce mandant, calculés par le serveur à partir du grand livre.'}
        actions={
          <>
            {detail?.report ? (
              <Button variant="secondary" loading={pdf.isPending} onClick={() => { if (detail.report) void download(detail.report.id, detail.report.number); }}>
                <Icon icon={Download} />
                Télécharger le décompte
              </Button>
            ) : null}
            {permissions.prepare && draft.data && draftLabel ? (
              <Button asChild>
                <Link href={ownerFundsPaths.batch(draft.data.id)}>{draftLabel}</Link>
              </Button>
            ) : null}
            <Menu>
              <MenuTrigger asChild>
                <IconButton label="Plus d’actions sur le reversement" icon={MoreHorizontal} variant="secondary" size="md" />
              </MenuTrigger>
              <MenuContent>
                <MenuItem icon={Landmark} href={ownerFundsPaths.requestsOf(id)}>Changements d’IBAN</MenuItem>
                {permissions.prepare && data ? <MenuItem icon={ShieldAlert} onSelect={() => { setHolding(true); }}>Poser une retenue</MenuItem> : null}
              </MenuContent>
            </Menu>
          </>
        }
      />
      {failure === null ? null : <ActionError title="Décompte non téléchargé" error={failure} />}
      {!data ? <ListLoading label="Chargement du compte du mandant" /> : null}
      {data ? (
        <KpiGrid>
          {detail ? <KpiCard label="Loyers encaissés" value={dashMoney(detail.calculation.collected)} detail={`sur ${dashMoney(detail.totals.called)} appelés`} /> : null}
          {detail ? <KpiCard label={rate ? `Honoraires, ${rate}` : `Honoraires, TVA ${taxText(detail.tax_rate_pcm)}`} value={dashMoney(detail.totals.fees)} detail="Retenus sur le reversement" /> : null}
          <KpiCard label="Net à reverser" value={moneyText(data.netPayable)} detail="Virement bancaire" />
          {detail ? <KpiCard label="Date" value={formatDateFr(detail.scheduled_on)} detail="Jour de reversement convenu" /> : null}
        </KpiGrid>
      ) : null}
      {detailQuery.isError && detailQuery.error instanceof OwnerFundsApiError && detailQuery.error.kind !== 'not_found' ? (
        <Alert tone="warning" title="Détail du mois indisponible">{detailQuery.error.message}</Alert>
      ) : null}
      {detail ? (
        <div className="grid grid-cols-1 items-start gap-3 xl:grid-cols-[minmax(0,1fr)_340px]">
          <div className="flex min-w-0 flex-col gap-3">
            <UnitLinesCard detail={detail} />
          </div>
          <div className="flex min-w-0 flex-col gap-3">
            <CalculationCard detail={detail} reversible={data?.netPayable ?? null} />
            <BeneficiaryCard name={detail.beneficiary.name} bankLast4={data ? data.bankLast4 : detail.beneficiary.bank_last4} />
            <PreviousPayoutsCard mandantId={id} previous={detail.previous} />
          </div>
        </div>
      ) : null}
      {data ? (
        <Card role="region" aria-label="Compte du mandant" className="gap-3">
          <h2 className="text-block-title text-fg">Compte du mandant</h2>
          <LedgerLines
            lines={[
              { label: 'Dû au mandant', value: moneyText(data.payable) },
              { label: 'Virements en cours', value: moneyText(data.inTransit) },
              { label: 'Loyers appelés non encaissés', value: moneyText(data.calledNotCollected) },
              { label: 'Honoraires dus', value: moneyText(data.feesDue) },
              { label: 'Honoraires estimés du mois en cours', value: moneyText(data.feesEstimated) },
              { label: 'Retenues', value: data.fullHold ? 'Blocage total' : moneyText(data.reserve) },
              { label: 'Compte de paiement', value: data.bankLast4 === null ? 'Aucun compte valide' : `IBAN •••• ${data.bankLast4}` },
            ]}
            total={{ label: 'Net reversible', value: moneyText(data.netPayable) }}
          />
          {data.exclusionReason ? <Alert tone="warning" title="Ce mandant n’est pas reversible">{exclusionLabel[data.exclusionReason]}</Alert> : null}
        </Card>
      ) : null}
      <HoldsCard mandantId={id} />
      <Card role="region" aria-label="Honoraires du mandant" className="gap-3">
        <h2 className="text-block-title text-fg">Honoraires du mandant</h2>
        <FeesTable mandantId={id} showMandant={false} />
      </Card>
      <PlaceHoldDialog target={holding && data ? { mandantId: id, name, currency: data.netPayable.currency } : null} onClose={() => { setHolding(false); }} />
    </>
  );
}
