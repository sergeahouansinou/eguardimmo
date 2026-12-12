<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Actions;

use App\Modules\Accounting\Enums\ErrorCode;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Models\LedgerMatch;
use App\Modules\Accounting\Models\LedgerMatchLine;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class MatchLedgerLines
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * @param  list<string>  $lineIds
     */
    public function handle(array $lineIds): LedgerMatch
    {
        $ids = array_values(array_unique($lineIds));

        if (count($ids) < 2) {
            throw ErrorCode::MatchInvalid->problem();
        }

        return DB::transaction(function () use ($ids): LedgerMatch {
            $lignes = JournalLine::query()->whereIn('id', $ids)->get();

            if ($lignes->count() !== count($ids)) {
                throw ErrorCode::MatchLineNotFound->problem();
            }

            $premiere = $lignes->firstOrFail();

            if ($lignes->contains(fn (JournalLine $ligne): bool => $ligne->account_id !== $premiere->account_id || $ligne->party_id !== $premiere->party_id || $ligne->currency !== $premiere->currency)) {
                throw ErrorCode::MatchInvalid->problem();
            }

            $compte = Account::query()->lockForUpdate()->findOrFail($premiere->account_id);

            if (LedgerMatchLine::query()->whereIn('journal_line_id', $ids)->exists()) {
                throw ErrorCode::MatchLineTaken->problem();
            }

            $debits = $lignes->sum(fn (JournalLine $ligne): int => (int) $ligne->debit->getAmount());
            $credits = $lignes->sum(fn (JournalLine $ligne): int => (int) $ligne->credit->getAmount());

            if ($debits !== $credits) {
                throw ErrorCode::MatchUnbalanced->problem();
            }

            $lettrage = LedgerMatch::query()->create([
                'account_id' => $compte->id,
                'party_id' => $premiere->party_id,
                'currency' => $premiere->currency,
                'sequence' => 1 + (int) LedgerMatch::query()->where('account_id', $compte->id)->max('sequence'),
            ]);

            foreach ($ids as $id) {
                LedgerMatchLine::query()->create(['ledger_match_id' => $lettrage->id, 'journal_line_id' => $id]);
            }

            $this->audit->handle('accounting.ledger.matched', subject: $lettrage, metadata: ['line_ids' => $ids]);

            return $lettrage;
        });
    }
}
