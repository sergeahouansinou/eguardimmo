'use client';

import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CircleAlert, CircleCheck, House, ReceiptText } from 'lucide-react';
import { formatNumber } from '../lib/amount';
import { plural } from '../lib/text';
import type { PortfolioPage } from './api/schemas';
import { monthName, roundMoney } from './format';

export function PortfolioKpis({ kpis, debtSelected, onShowDebts }: { kpis: PortfolioPage['kpis']; debtSelected: boolean; onShowDebts: () => void }) {
  const { units, month, debt } = kpis;
  const vacant = units.vacant === 0 ? 'aucun vacant' : plural(units.vacant, 'vacant');
  const rate = month.collection_rate_basis_points;
  return (
    <KpiGrid>
      <KpiCard
        icon={House}
        label="Lots sous mandat"
        value={units.under_mandate}
        detail={`${plural(units.rented, 'loué')} · ${vacant}${units.under_mandate === units.total ? '' : ` · ${plural(units.total, 'lot')} au total`}`}
      />
      <KpiCard icon={ReceiptText} label="Loyers appelés" value={roundMoney(month.rent_called)} detail="charges comprises, par mois" />
      <KpiCard
        icon={CircleCheck}
        label={`Encaissé en ${monthName(month.month)}`}
        value={roundMoney(month.rent_collected)}
        detail={rate === null ? 'aucun loyer appelé ce mois' : `${formatNumber(rate / 100, 1)} % des loyers appelés`}
      />
      <KpiCard
        icon={CircleAlert}
        label="Dettes locataires"
        value={roundMoney(debt.amount)}
        tone={debt.amount.amount > 0 ? 'danger' : 'default'}
        detail={debt.units === 0 ? 'aucun lot concerné' : plural(debt.units, 'lot concerné', 'lots concernés')}
        {...(debt.units > 0 ? { action: 'Voir les lots en dette', selected: debtSelected, onSelect: onShowDebts } : {})}
      />
    </KpiGrid>
  );
}
