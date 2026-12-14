<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Actions;

use App\Modules\Parties\PublicApi\PartyLinks;
use App\Modules\Recovery\Data\DebtLineData;
use App\Modules\Recovery\Data\FollowUpData;
use App\Modules\Recovery\Enums\ActType;
use App\Modules\Recovery\Enums\ErrorCode;
use App\Modules\Recovery\Enums\ReminderOutcome;
use App\Modules\Recovery\Events\RecoveryReminderRequested;
use App\Modules\Recovery\Models\RecoveryAct;
use App\Modules\Recovery\Models\RecoveryReminder;
use App\Modules\Recovery\Models\RecoveryReminderBatch;
use App\Modules\Recovery\Queries\DebtBook;
use App\Modules\Recovery\Queries\DebtFollowUps;
use App\Modules\Recovery\Support\CaseLock;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

final readonly class RemindDebtors
{
    public function __construct(
        private CaseLock $verrou,
        private DebtBook $livre,
        private DebtFollowUps $suivis,
        private PartyLinks $comptes,
        private CurrentOrganization $organisation,
        private RecordAudit $audit,
    ) {}

    /**
     * Relance les locataires choisis sur leurs sommes échues, lues au grand livre : une relance par bail, locataire et jour,
     * inscrite au carnet du dossier actif s'il existe. Sans compte, rien n'est écrit : le message n'arriverait à personne.
     * La même clé avec la même sélection rend le premier résultat ; avec une autre sélection, 409.
     *
     * @param  list<array{lease_id: string, party_id: string}>  $targets
     * @return array{batch: RecoveryReminderBatch, replayed: bool}
     */
    public function handle(array $targets, string $cle, string $userId, CarbonImmutable $today): array
    {
        $empreintes = array_map(fn (array $t): string => $t['lease_id'].'|'.$t['party_id'], $targets);
        sort($empreintes);
        $empreinte = hash('sha256', implode(',', $empreintes));

        return DB::transaction(function () use ($targets, $cle, $userId, $today, $empreintes, $empreinte): array {
            $this->verrou->acquire();
            $existant = RecoveryReminderBatch::query()->where('author_user_id', $userId)->where('idempotency_key', $cle)->first();

            if ($existant !== null) {
                return $existant->fingerprint === $empreinte
                    ? ['batch' => $existant, 'replayed' => true]
                    : throw ErrorCode::IdempotencyKeyReused->problem('Cette clé d\'idempotence a déjà servi à une autre sélection : utilisez une nouvelle clé.');
            }

            $lot = RecoveryReminderBatch::query()->create(['author_user_id' => $userId, 'idempotency_key' => $cle, 'fingerprint' => $empreinte, 'results' => []]);
            $dettes = [];

            foreach ($this->livre->read($today)->lines as $ligne) {
                $dettes[$ligne->leaseId.'|'.$ligne->partyId] = $ligne;
            }

            $choisies = array_values(array_intersect_key($dettes, array_flip($empreintes)));
            $suivis = [];

            foreach ($this->suivis->of($choisies, $today) as $rang => $suivi) {
                $suivis[$choisies[$rang]->leaseId.'|'.$choisies[$rang]->partyId] = $suivi;
            }

            $comptes = $choisies === [] ? [] : $this->comptes->accountsOf(array_values(array_unique(array_map(fn (DebtLineData $l): string => $l->partyId, $choisies))));
            $faites = RecoveryReminder::query()
                ->where('reminded_on', '>=', $today->toDateString())
                ->get()
                ->mapWithKeys(fn (RecoveryReminder $r): array => [$r->lease_id.'|'.$r->party_id => true]);
            $resultats = [];

            foreach ($targets as $cible) {
                $paire = $cible['lease_id'].'|'.$cible['party_id'];
                $ligne = $dettes[$paire] ?? null;
                $issue = match (true) {
                    $ligne === null => ReminderOutcome::NothingDue,
                    $faites->has($paire) => ReminderOutcome::AlreadyReminded,
                    ! isset($comptes[$cible['party_id']]) => ReminderOutcome::NoAccount,
                    default => ReminderOutcome::Queued,
                };

                if ($issue === ReminderOutcome::Queued) {
                    $this->relancer($lot, $ligne, $suivis[$paire] ?? null, $userId, $today);
                }

                $resultats[] = [
                    'lease_id' => $cible['lease_id'],
                    'party_id' => $cible['party_id'],
                    'status' => $issue->value,
                    'reminded_on' => $issue === ReminderOutcome::Queued ? $today->toDateString() : null,
                    'case_id' => $issue === ReminderOutcome::Queued ? ($suivis[$paire] ?? null)?->caseId : null,
                ];
            }

            $lot->results = $resultats;
            $lot->save();

            return ['batch' => $lot, 'replayed' => false];
        });
    }

    private function relancer(RecoveryReminderBatch $lot, DebtLineData $ligne, ?FollowUpData $suivi, string $userId, CarbonImmutable $today): void
    {
        $acte = $suivi?->caseId === null ? null : RecoveryAct::query()->create([
            'case_id' => $suivi->caseId,
            'type' => ActType::Reminder,
            'performed_on' => $today->toDateString(),
            'author_user_id' => $userId,
            'note' => 'Relance envoyée au locataire par notification.',
        ]);
        $relance = RecoveryReminder::query()->create([
            'batch_id' => $lot->id,
            'lease_id' => $ligne->leaseId,
            'party_id' => $ligne->partyId,
            'reminded_on' => $today->toDateString(),
            'due_date' => $ligne->oldestDueDate,
            'currency' => $ligne->outstanding->getCurrency()->getCode(),
            'amount_due' => $ligne->outstanding,
            'act_id' => $acte?->id,
            'sent_by_user_id' => $userId,
        ]);

        $this->audit->handle('recovery.reminder.sent', subject: $relance, metadata: ['lease_id' => $ligne->leaseId, 'case_id' => $suivi?->caseId]);

        RecoveryReminderRequested::dispatch($relance->id, $this->organisation->id(), $ligne->leaseId, $ligne->partyId, (string) $ligne->oldestDueDate);
    }
}
