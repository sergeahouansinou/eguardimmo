<?php

declare(strict_types=1);

namespace App\Modules\Banking\Queries;

use App\Modules\Accounting\PublicApi\BankBook;
use App\Modules\Banking\Enums\MatchSide;
use App\Modules\Banking\Models\BankMatchItem;
use App\Modules\Banking\Models\OrganizationBankAccount;
use Money\Currency;

/**
 * Écritures pointées ou à pointer sur les comptes bancaires suivis.
 */
final readonly class EntryStates
{
    public function __construct(private BankBook $banque) {}

    /**
     * @param  list<string>  $entryIds
     * @return array<string, bool> vrai si toutes les lignes suivies de l'écriture sont pointées ; une écriture sans ligne suivie est absente
     */
    public function of(array $entryIds): array
    {
        if ($entryIds === []) {
            return [];
        }

        $suivis = [];

        foreach (OrganizationBankAccount::query()->get() as $compte) {
            $cle = $compte->ledger_role->value.'|'.$compte->currency;
            $depuis = $compte->reconciliation_from->toDateString();

            if (! isset($suivis[$cle]) || $depuis < $suivis[$cle]['depuis']) {
                $suivis[$cle] = ['role' => $compte->ledger_role->accountRole(), 'devise' => $compte->currency, 'depuis' => $depuis];
            }
        }

        $ecritureDe = [];

        foreach ($suivis as $suivi) {
            foreach ($this->banque->ofEntries($suivi['role'], new Currency($suivi['devise']), $entryIds) as $ligne) {
                if ($ligne->entryDate >= $suivi['depuis']) {
                    $ecritureDe[$ligne->lineId] = $ligne->entryId;
                }
            }
        }

        $pointees = [];

        foreach (array_chunk(array_keys($ecritureDe), 500) as $lot) {
            foreach (BankMatchItem::query()->where('side', MatchSide::JournalLine)->whereNull('undone_at')->whereIn('ref_id', $lot)->pluck('ref_id')->all() as $id) {
                $pointees[(string) $id] = true;
            }
        }

        $etats = [];

        foreach ($ecritureDe as $ligne => $ecriture) {
            $etats[$ecriture] = ($etats[$ecriture] ?? true) && isset($pointees[$ligne]);
        }

        return $etats;
    }
}
