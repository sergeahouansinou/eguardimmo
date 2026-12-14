<?php

declare(strict_types=1);

namespace App\Modules\Banking\Queries;

use App\Modules\Accounting\Data\BankBookLineData;
use App\Modules\Accounting\PublicApi\BankBook;
use App\Modules\Banking\Enums\MatchSide;
use App\Modules\Banking\Enums\TargetType;
use App\Modules\Banking\Models\BankMatchItem;
use App\Modules\Banking\Models\BankStatementLine;
use App\Modules\Banking\Models\OrganizationBankAccount;
use Money\Currency;

/**
 * Écritures en face des lignes de relevé d'une page : celles du pointage, sinon celles de la proposition. Attend des lignes déjà
 * passées par `BankLines::decorateMany`.
 */
final readonly class PairedBookLines
{
    public function __construct(private BankBook $livre) {}

    /**
     * @param  iterable<BankStatementLine>  $lignes
     */
    public function attach(iterable $lignes): void
    {
        $lignes = [...$lignes];
        $pointages = array_values(array_filter(array_map(fn (BankStatementLine $l): mixed => $l->getAttribute('active_match_id'), $lignes)));
        $pointees = $pointages === [] ? collect() : BankMatchItem::query()->where('side', MatchSide::JournalLine)->whereNull('undone_at')
            ->whereIn('match_id', $pointages)->orderBy('id')->get()->groupBy('match_id');

        $voulues = [];
        $paires = [];

        foreach ($lignes as $ligne) {
            $pointage = $ligne->getAttribute('active_match_id');
            $proposition = $ligne->getAttribute('best_suggestion');

            if ($pointage !== null) {
                $ids = $pointees->get($pointage)?->pluck('ref_id')->all() ?? [];
                $relation = 'match';
            } else {
                $ids = array_column(array_filter($proposition->targets ?? [], fn (array $cible): bool => $cible['type'] === TargetType::JournalLine->value), 'id');
                $relation = 'suggestion';
            }

            $paires[$ligne->id] = [$ids, $relation];
            $voulues[$ligne->bank_account_id] = [...($voulues[$ligne->bank_account_id] ?? []), ...$ids];
        }

        $ecritures = [];

        foreach (OrganizationBankAccount::query()->whereIn('id', array_keys(array_filter($voulues)))->get() as $compte) {
            $ecritures += $this->livre->find($compte->ledger_role->accountRole(), new Currency($compte->currency), array_values(array_map(strval(...), $voulues[$compte->id])));
        }

        foreach ($lignes as $ligne) {
            [$ids, $relation] = $paires[$ligne->id];
            $trouvees = array_values(array_filter(array_map(fn (mixed $id): ?BankBookLineData => $ecritures[(string) $id] ?? null, $ids)));
            $ligne->setAttribute('book_lines', array_map(fn (BankBookLineData $e): array => ['line' => $e, 'relation' => $relation], $trouvees));
        }
    }
}
