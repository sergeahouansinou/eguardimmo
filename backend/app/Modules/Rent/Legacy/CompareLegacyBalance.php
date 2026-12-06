<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Leases\PublicApi\LegacyAmounts;
use App\Shared\Legacy\LegacyImport;
use Carbon\CarbonImmutable;
use Illuminate\Database\Connection;
use Illuminate\Database\Query\Builder;
use Money\Currencies\ISOCurrencies;
use Money\Currency;

/**
 * Rapproche, bail par bail, le solde repris au grand livre du solde que calculait l'ancienne application
 * (appels, pénalités et factures échus, moins paiements et avoirs). Suppose le contexte d'organisation.
 */
final readonly class CompareLegacyBalance
{
    // Les soldes se comparent à l'échelle la plus fine, deux décimales (l'ancienne base) ou plus : aucun arrondi ne masque un écart.
    private const string LEGACY_SCALE = 'EUR';

    public function __construct(private LedgerReader $lecteur) {}

    public function handle(LegacyImport $import, LegacyRentLease $bail, CarbonImmutable $today): void
    {
        $monnaies = new ISOCurrencies;
        $precision = $monnaies->subunitFor($bail->currency);
        $echelle = $precision > $monnaies->subunitFor(new Currency(self::LEGACY_SCALE)) ? $bail->currency->getCode() : self::LEGACY_SCALE;
        $decimales = $monnaies->subunitFor(new Currency($echelle));

        $ancien = $this->legacyBalance($import, $bail->legacyId, $echelle, $today);
        $repris = (int) $this->lecteur->dueByLease($bail->lease->id, $bail->currency, $today)->getAmount();
        $repris *= (int) (10 ** ($decimales - $precision));

        if ($ancien !== $repris) {
            $import->anomaly('user_announce', $bail->legacyId, sprintf(
                'Solde repris différent de l\'ancien calcul : ancien %s, repris %s (%s).',
                $this->decimal($ancien, $decimales),
                $this->decimal($repris, $decimales),
                $bail->currency->getCode(),
            ));
        }
    }

    /**
     * @param  non-empty-string  $echelle
     */
    private function legacyBalance(LegacyImport $import, int $leaseId, string $echelle, CarbonImmutable $today): int
    {
        $demain = $today->addDay()->toDateString();
        $total = fn (Builder $requete, string $colonne): int => $this->sum($requete, $colonne, $echelle);
        $du = fn (string $table): Builder => $import->source($table)->where("{$table}.user_announce_id", $leaseId);

        $solde = $total($du('receipts')->whereNull('cancelled_at')->where('month_start', '<', $demain), 'total');

        $solde -= $total($du('payments')
            ->leftJoin('payment_reasons', 'payment_reasons.id', '=', 'payments.payment_reason_id')
            ->leftJoin('receipts', 'receipts.id', '=', 'payments.receipt_id')
            ->whereNull('payments.deleted_at')
            ->where('payments.payment_date', '<', $demain)
            ->where(fn (Builder $q) => $q->whereNull('payment_reasons.code')->orWhere('payment_reasons.code', '<>', 'INITIAL_DEPOSIT'))
            ->where(fn (Builder $q) => $q->whereNull('payments.receipt_id')->orWhere(fn (Builder $l) => $l->whereNotNull('receipts.id')->whereNull('receipts.cancelled_at'))), 'payments.amount');

        if ($this->exists($import, 'recoveries')) {
            $solde += $total($du('recoveries')->whereNull('deleted_at')->where('opened_at', '<', $demain), 'penalty_amount');
        }

        if ($this->exists($import, 'invoices')) {
            $factures = fn (): Builder => $du('invoices')->whereNull('deleted_at')->whereNotNull('issue_date')->where('status', '<>', 'draft');
            $solde += $total($factures()->where('issue_date', '<', $demain), 'total_ttc');
            $solde -= $total($factures()->whereNotNull('cancelled_at')->where('cancelled_at', '<', $demain), 'total_ttc');
        }

        if ($this->exists($import, 'credit_notes')) {
            $avoirs = fn (): Builder => $du('credit_notes')->whereNull('deleted_at')->where('settlement_type', 'compensation');
            $solde -= $total($avoirs()->where('created_at', '<', $demain), 'amount');
            $solde += $total($avoirs()->whereNotNull('cancelled_at')->where('cancelled_at', '<', $demain), 'amount');
        }

        return $solde;
    }

    /**
     * @param  non-empty-string  $echelle
     */
    private function sum(Builder $requete, string $colonne, string $echelle): int
    {
        $total = 0;

        foreach ($requete->pluck($colonne) as $valeur) {
            $total += LegacyAmounts::convert($valeur ?? 0, $echelle)->minor ?? 0;
        }

        return $total;
    }

    private function exists(LegacyImport $import, string $table): bool
    {
        $connexion = $import->source($table)->getConnection();

        return $connexion instanceof Connection && $connexion->getSchemaBuilder()->hasTable($table);
    }

    private function decimal(int $valeur, int $decimales): string
    {
        $unite = (int) (10 ** $decimales);

        return sprintf('%s%d,%s', $valeur < 0 ? '-' : '', intdiv(abs($valeur), $unite), str_pad((string) (abs($valeur) % $unite), $decimales, '0', STR_PAD_LEFT));
    }
}
