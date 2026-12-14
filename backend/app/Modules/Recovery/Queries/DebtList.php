<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Recovery\Data\DebtFilters;
use App\Modules\Recovery\Data\DebtLineData;
use App\Modules\Recovery\Data\DebtPageData;
use App\Modules\Recovery\Data\DebtRowData;
use App\Modules\Recovery\Enums\CaseStatus;
use App\Modules\Recovery\Enums\DebtTab;
use App\Modules\Recovery\Models\RecoveryCase;
use App\Modules\Recovery\Models\RecoveryCaseItem;
use App\Modules\Recovery\Support\Aging;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Money\Currency;
use Money\Money;

/**
 * Dettes des locataires par onglet : en cours, plans d'apurement, procédures (dossier transmis ou remis au commissaire de
 * justice), soldées (dossiers clos).
 */
final readonly class DebtList
{
    public function __construct(
        private DebtBook $livre,
        private DebtRows $rangees,
        private OutstandingAmounts $restes,
    ) {}

    public function page(DebtFilters $filtres, CarbonImmutable $today): DebtPageData
    {
        $livre = $this->livre->read($today);
        $enCours = $this->rangees->of($livre->lines, $today);
        $classes = array_count_values(array_map(fn (DebtRowData $r): string => self::ongletDe($r)->value, $enCours));
        $onglets = [
            DebtTab::Current->value => $classes[DebtTab::Current->value] ?? 0,
            DebtTab::Plan->value => $classes[DebtTab::Plan->value] ?? 0,
            DebtTab::Procedure->value => $classes[DebtTab::Procedure->value] ?? 0,
            DebtTab::Settled->value => RecoveryCase::query()->where('status', CaseStatus::Closed->value)->count(),
        ];
        $candidates = $filtres->tab === DebtTab::Settled
            ? $this->soldees($today, $livre->total->getCurrency())
            : array_values(array_filter($enCours, fn (DebtRowData $r): bool => self::ongletDe($r) === $filtres->tab));
        $retenues = array_values(array_filter($candidates, fn (DebtRowData $r): bool => $this->retient($r, $filtres, $today)));
        usort($retenues, fn (DebtRowData $a, DebtRowData $b): int => self::compare($a, $b, $filtres));
        $reste = new Money(0, $livre->total->getCurrency());

        foreach ($retenues as $rangee) {
            $reste = $reste->add($rangee->line->outstanding);
        }

        return new DebtPageData(
            array_slice($retenues, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            count($retenues),
            $reste,
            $enCours,
            $livre,
            $onglets,
            $filtres->page,
            $filtres->perPage,
        );
    }

    /**
     * @return list<DebtRowData>
     */
    private function soldees(CarbonImmutable $today, Currency $devise): array
    {
        $dossiers = RecoveryCase::query()->with('items')->where('status', CaseStatus::Closed->value)->get();
        $ouvertes = [];

        foreach ($dossiers as $dossier) {
            foreach ($dossier->items->whereNull('removed_at') as $ligne) {
                /** @var RecoveryCaseItem $ligne */
                $ouvertes[] = $ligne;
            }
        }

        $restes = $this->restes->of($ouvertes);
        $zero = new Money(0, $devise);
        $lignes = [];

        foreach ($dossiers as $dossier) {
            $du = $zero;
            $ancienne = null;

            foreach ($dossier->items->whereNull('removed_at') as $ligne) {
                /** @var RecoveryCaseItem $ligne */
                $reste = $restes[$ligne->item_id] ?? null;
                $du = $reste !== null && $reste->isPositive() ? $du->add($reste) : $du;
                $ancienne = min($ancienne ?? '9999-12-31', $ligne->due_date->toDateString());
            }

            $lignes[] = new DebtLineData($dossier->debtor_party_id, $dossier->lease_id, [], $du, $zero, $ancienne, $dossier->id);
        }

        return $this->rangees->of($lignes, $today);
    }

    private static function ongletDe(DebtRowData $rangee): DebtTab
    {
        return match (true) {
            $rangee->followUp->procedure => DebtTab::Procedure,
            $rangee->followUp->caseStatus === CaseStatus::InPlan => DebtTab::Plan,
            default => DebtTab::Current,
        };
    }

    private function retient(DebtRowData $r, DebtFilters $f, CarbonImmutable $today): bool
    {
        $jours = $r->line->caseId !== null || $r->line->oldestDueDate === null ? null : Aging::days($r->line->oldestDueDate, $today);
        $montant = (int) $r->line->outstanding->getAmount();

        return ($f->term === null || self::contient($r, $f->term, $f->termIn))
            && ($f->ageMin === null || ($jours !== null && $jours >= $f->ageMin))
            && ($f->ageMax === null || ($jours !== null && $jours <= $f->ageMax))
            && ($f->amountMin === null || $montant >= $f->amountMin)
            && ($f->amountMax === null || $montant <= $f->amountMax)
            && ($f->propertyId === null || $r->unit?->propertyId === $f->propertyId)
            && ($f->mandantPartyId === null || $r->mandantPartyId === $f->mandantPartyId)
            && ($f->nextStep === null || $r->followUp->nextStep === $f->nextStep)
            && ($f->lastReminder === null || self::relanceeSelon($r->followUp->lastReminderOn, $f->lastReminder, $today));
    }

    private static function relanceeSelon(?string $dernier, string $critere, CarbonImmutable $today): bool
    {
        if ($critere === 'never' || $dernier === null) {
            return $critere === 'never' && $dernier === null;
        }

        $jours = Aging::days($dernier, $today);

        return match ($critere) {
            'within_7' => $jours <= 7,
            'over_7' => $jours > 7,
            default => $jours > 30,
        };
    }

    private static function contient(DebtRowData $r, string $terme, string $dans): bool
    {
        $lot = $r->unit === null ? [] : [$r->unit->reference, $r->unit->propertyName, $r->unit->address['line1'], $r->unit->address['postal_code'], $r->unit->address['city']];
        $textes = match ($dans) {
            'tenant' => [$r->partyName],
            'property' => $lot,
            'mandant' => [$r->mandantName],
            default => [$r->partyName, $r->leaseReference, $r->mandantName, ...$lot],
        };
        $cherche = self::normalise($terme);

        foreach ($textes as $texte) {
            if ($texte !== null && str_contains(self::normalise($texte), $cherche)) {
                return true;
            }
        }

        return false;
    }

    private static function normalise(string $texte): string
    {
        return Str::lower(Str::ascii($texte));
    }

    private static function compare(DebtRowData $a, DebtRowData $b, DebtFilters $f): int
    {
        $ordre = match ($f->sort) {
            'tenant' => strcmp(self::normalise((string) $a->partyName), self::normalise((string) $b->partyName)),
            'outstanding' => $a->line->outstanding->compare($b->line->outstanding),
            'due_date' => strcmp((string) $a->line->oldestDueDate, (string) $b->line->oldestDueDate),
            default => strcmp((string) $b->line->oldestDueDate, (string) $a->line->oldestDueDate),
        };

        return ($f->direction === 'asc' ? $ordre : -$ordre)
            ?: strcmp($a->line->leaseId.$a->line->partyId.$a->line->caseId, $b->line->leaseId.$b->line->partyId.$b->line->caseId);
    }
}
