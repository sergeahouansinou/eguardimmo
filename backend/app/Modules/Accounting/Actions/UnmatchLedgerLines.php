<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Actions;

use App\Modules\Accounting\Enums\ErrorCode;
use App\Modules\Accounting\Models\LedgerMatch;
use App\Modules\Accounting\Models\LedgerMatchLine;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class UnmatchLedgerLines
{
    public function __construct(private RecordAudit $audit) {}

    public function handle(string $matchId): void
    {
        DB::transaction(function () use ($matchId): void {
            $lettrage = LedgerMatch::query()->lockForUpdate()->find($matchId) ?? throw ErrorCode::MatchNotFound->problem();

            $lignes = LedgerMatchLine::query()->where('ledger_match_id', $lettrage->id)->pluck('journal_line_id')->all();
            LedgerMatchLine::query()->where('ledger_match_id', $lettrage->id)->delete();
            $lettrage->delete();
            $this->audit->handle('accounting.ledger.unmatched', subject: $lettrage, metadata: ['line_ids' => $lignes]);
        });
    }
}
