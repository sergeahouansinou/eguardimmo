<?php

declare(strict_types=1);

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\ItemType;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Rent\Events\InstallmentOverdue;
use App\Modules\Rent\Events\NoticeIssued;
use App\Modules\Rent\Events\PaymentRecorded;
use App\Modules\Rent\Events\ReceiptIssued;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Models\Payment;
use App\Modules\Rent\Models\RentSchedule;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Queue;
use Money\Currency;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Legacy\LegacyDatabase;
use Tests\Feature\Legacy\LegacyRentalDatabase as A;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse(A::AUJOURDHUI));
    A::prepare();
    $this->fr = A::agency();
});

function reprendre(): void
{
    test()->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();
    test()->artisan('legacy:import', ['module' => 'rent'])->assertSuccessful();
}

function cible(string $table, int $legacyId): ?string
{
    return DB::table('legacy_mappings')->where('source_table', $table)->where('source_id', (string) $legacyId)
        ->whereIn('target', ['lease', 'installment', 'payment'])->value('target_id');
}

function echeance(int $avis): Installment
{
    return L::dans(test()->fr['org'], fn (): Installment => Installment::query()->with('lines')->findOrFail(cible('receipts', $avis)));
}

function paiement(int $id): Payment
{
    return L::dans(test()->fr['org'], fn (): Payment => Payment::query()->findOrFail(cible('payments', $id)));
}

function resteDu(int $avis): int
{
    return L::dans(test()->fr['org'], fn (): int => (int) app(LedgerReader::class)->outstanding(ItemType::Installment, (string) cible('receipts', $avis), new Currency('EUR'))->getAmount());
}

function soldeDuBail(int $bail = 1): int
{
    return L::dans(test()->fr['org'], fn (): int => (int) app(LedgerReader::class)->dueByLease((string) cible('user_announce', $bail), new Currency('EUR'))->getAmount());
}

function signalements(string $nature, string $table, int $id): array
{
    return array_keys(array_filter(A::lastReport()[$nature][$table] ?? [], fn (array $ids): bool => in_array((string) $id, $ids, true)));
}

function oublierSession(): void
{
    auth()->forgetGuards();
    app()->forgetScopedInstances();
    app()->forgetInstance(CurrentOrganization::class);
}

function historiqueSimple(): void
{
    A::lease(1);
    A::receipt(1, 1, 9, ['is_paid' => true]);
    A::receipt(2, 1, 10);
    A::receipt(3, 1, 11);
    A::payment(1, 1, 1, '700.00', '2026-09-04');
    A::payment(2, 1, 2, '200.50', '2026-10-06');
}

it('reprend échéances, paiements et écritures avec un reste dû exact, sans événement ni document', function (): void {
    Event::fake([PaymentRecorded::class, InstallmentOverdue::class, NoticeIssued::class, ReceiptIssued::class]);
    Notification::fake();
    Queue::fake();
    historiqueSimple();

    reprendre();

    expect(echeance(1)->status->value)->toBe('paid')
        ->and(echeance(2)->status->value)->toBe('partially_paid')
        ->and(echeance(3)->status->value)->toBe('issued')
        ->and([resteDu(1), resteDu(2), resteDu(3)])->toBe([0, 49950, 70000])
        ->and(soldeDuBail())->toBe(119950)
        ->and(echeance(1)->created_at?->toDateTimeString())->toBe('2026-09-01 08:00:00')
        ->and(echeance(1)->issued_on?->toDateString())->toBe('2026-09-01')
        ->and(echeance(1)->lines->pluck('component_key')->all())->toBe(['rent', 'charges_provision'])
        ->and(echeance(1)->party_id)->toBe($this->fr['party']->id)
        ->and(echeance(3)->overdue_notified_at)->not->toBeNull()
        ->and(paiement(2)->idempotency_key)->toBe('legacy:payment:2')
        ->and(paiement(2)->received_on->toDateString())->toBe('2026-10-06')
        ->and(signalements('anomalies', 'user_announce', 1))->each->not->toStartWith('Solde repris différent');

    expect(DB::table('journal_entries')->orderBy('number')->pluck('idempotency_key')->all())
        ->toBe(['legacy:receipt:1', 'legacy:payment:1', 'legacy:receipt:2', 'legacy:payment:2', 'legacy:receipt:3'])
        ->and(DB::table('rent_notices')->count() + DB::table('rent_receipts')->count())->toBe(0)
        ->and(AuditLog::query()->where('action', 'rent.installment.imported')->count())->toBe(3)
        ->and(AuditLog::query()->where('action', 'rent.payment.imported')->count())->toBe(2);

    Event::assertNothingDispatched();
    Notification::assertNothingSent();
    Queue::assertNothingPushed();
    $this->artisan('accounting:verify-ledger')->assertSuccessful();
});

it('ne comble pas le passé et ne signale aucun ancien impayé à la génération planifiée', function (): void {
    A::lease(1, ['start_date' => '2026-01-01 00:00:00']);
    A::receipt(1, 1, 3);
    reprendre();
    Event::fake([InstallmentOverdue::class]);

    $periodes = fn (): array => DB::table('installments')->orderBy('period_start')->pluck('period_start')->map(fn (string $d): string => substr($d, 0, 10))->all();

    $this->artisan('rent:generate')->assertSuccessful();
    expect($periodes())->toBe(['2026-03-01', '2026-11-01']);

    $this->travelTo(CarbonImmutable::parse('2026-11-26 06:00:00'));
    $this->artisan('rent:generate')->assertSuccessful();

    expect($periodes())->toBe(['2026-03-01', '2026-11-01', '2026-12-01'])
        ->and(L::dans($this->fr['org'], fn (): string => RentSchedule::query()->sole()->billing_from->toDateString()))->toBe('2026-11-01');
    Event::assertNotDispatched(InstallmentOverdue::class);
});

it('démarre l\'échéancier après la dernière période reprise', function (): void {
    historiqueSimple();
    reprendre();

    $this->travelTo(CarbonImmutable::parse('2026-11-26 06:00:00'));
    $this->artisan('rent:generate')->assertSuccessful();

    expect(L::dans($this->fr['org'], fn (): string => RentSchedule::query()->sole()->billing_from->toDateString()))->toBe('2026-12-01')
        ->and(DB::table('installments')->count())->toBe(4);
});

it('se lit par les routes de l\'organisation et du locataire', function (string $pays, string $devise, string $montant, int $attendu): void {
    $agence = $pays === 'FR' ? $this->fr : A::agency($pays, 2);
    $n = $pays === 'FR' ? 1 : 2;
    A::lease(1, ['agency_id' => $n, 'announce_id' => $n * 10, 'announce_unit_id' => $n * 10, 'tenant_id' => $n * 10, 'rent' => $montant, 'charges' => '0.00']);
    A::receipt(1, 1, 10, ['agency_id' => $n, 'generated_for' => $n * 10, 'rent' => $montant, 'charges' => '0.00', 'total' => $montant, 'is_paid' => true]);
    A::receipt(2, 1, 11, ['agency_id' => $n, 'generated_for' => $n * 10, 'rent' => $montant, 'charges' => '0.00', 'total' => $montant]);
    A::payment(1, 1, 1, $montant, '2026-10-04');

    reprendre();

    $org = "/api/v1/org/{$agence['org']->id}/rent";
    $bail = cible('user_announce', 1);
    $this->actingAs(L::titulaire($agence['org']));

    $this->getJson("{$org}/installments")->assertOk()->assertJsonCount(2, 'data');
    $this->getJson("{$org}/installments/".cible('receipts', 1))->assertOk()
        ->assertJsonPath('data.amounts.total', ['amount' => $attendu, 'currency' => $devise])
        ->assertJsonPath('data.status', 'paid')
        ->assertJsonPath('data.notice', null)
        ->assertJsonPath('data.receipt', null)
        ->assertJsonPath('data.receipt_state', 'on_demand');
    $this->getJson("{$org}/payments")->assertOk()->assertJsonCount(1, 'data');
    $this->getJson("{$org}/leases/{$bail}/balance")->assertOk();
    $this->postJson("{$org}/receipts/issue-pending")->assertOk()->assertJsonPath('data.issued', 0)->assertJsonPath('data.failed', []);

    oublierSession();
    $this->actingAs($agence['tenant']);
    $this->getJson('/api/v1/tenant/rent/installments')->assertOk()->assertJsonCount(2, 'data');
    $this->getJson('/api/v1/tenant/rent/installments/'.cible('receipts', 2))->assertOk()
        ->assertJsonPath('data.outstanding', ['amount' => $attendu, 'currency' => $devise]);
    $this->getJson('/api/v1/tenant/rent/payments')->assertOk()->assertJsonCount(1, 'data');

    expect(DB::table('rent_receipts')->count())->toBe(0);
})->with([
    'France' => ['FR', 'EUR', '650.00', 65000],
    'Bénin' => ['BJ', 'XOF', '65000.00', 65000],
]);

it('rend à l\'émission automatique une échéance reprise qu\'un nouvel encaissement solde', function (): void {
    A::lease(1);
    A::receipt(1, 1, 11);
    A::payment(1, 1, 1, '100.00', '2026-11-04');
    reprendre();
    $this->actingAs(L::titulaire($this->fr['org']));
    $org = "/api/v1/org/{$this->fr['org']->id}/rent";
    config(['rent.gotenberg.url' => 'http://gotenberg.test']);
    Http::fake(['gotenberg.test/*' => Http::response('erreur', 500)]);

    $this->postJson("{$org}/payments", [
        'lease_id' => cible('user_announce', 1), 'amount' => 60000, 'method' => 'transfer', 'received_on' => '2026-11-16', 'idempotency_key' => 'nouvel-encaissement',
    ])->assertCreated();

    $this->getJson("{$org}/installments/".cible('receipts', 1))->assertOk()
        ->assertJsonPath('data.status', 'paid')
        ->assertJsonPath('data.receipt_state', 'pending');
});

it('reprend les annulations, le solde d\'ouverture et le trop-perçu imputé sur l\'avis suivant', function (): void {
    A::lease(1);
    A::receipt(1, 1, 9, ['month' => 'MIGRATION', 'is_opening_balance' => true, 'rent' => '300.00', 'charges' => '0.00', 'total' => '300.00']);
    A::receipt(2, 1, 9, ['cancelled_at' => '2026-09-02 10:00:00', 'cancellation_reason' => 'Erreur de saisie']);
    A::receipt(3, 1, 9);
    A::payment(1, 1, 3, '1500.00', '2026-09-04');
    A::receipt(4, 1, 10);
    A::payment(2, 1, 4, '700.00', '2026-10-04', ['deleted_at' => '2026-10-05 09:00:00']);
    A::payment(3, 1, 2, '700.00', '2026-10-06');

    reprendre();

    expect(echeance(1)->kind->value)->toBe('adjustment')
        ->and(echeance(1)->lines->sole()->component_key)->toBe('legacy_opening')
        ->and(echeance(2)->status->value)->toBe('cancelled')
        ->and(echeance(2)->ledger_entry_id)->toBeNull()
        ->and(echeance(3)->kind->value)->toBe('periodic')
        ->and([resteDu(1), resteDu(3), resteDu(4)])->toBe([0, 0, 20000])
        ->and(echeance(4)->status->value)->toBe('partially_paid')
        ->and(paiement(2)->status->value)->toBe('cancelled')
        ->and(paiement(2)->ledger_entry_id)->toBeNull()
        ->and(paiement(3)->status->value)->toBe('cancelled')
        ->and(soldeDuBail())->toBe(20000)
        ->and(signalements('anomalies', 'payments', 1))->toContain('Trop-perçu : surplus conservé en avance sur le bail.')
        ->and(signalements('anomalies', 'user_announce', 1))->each->not->toStartWith('Solde repris différent');

    expect(DB::table('journal_entries')->where('idempotency_key', 'legacy:advance:4:0')->exists())->toBeTrue();
    $this->artisan('accounting:verify-ledger')->assertSuccessful();
});

it('date l\'appel du premier paiement quand l\'avis a été saisi après', function (): void {
    A::lease(1);
    A::receipt(1, 1, 10, ['created_at' => '2026-10-20 08:00:00', 'is_paid' => true]);
    A::payment(1, 1, 1, '700.00', '2026-10-03', ['payment_method_id' => 1]);

    reprendre();

    expect(echeance(1)->issued_on?->toDateString())->toBe('2026-10-03')
        ->and(resteDu(1))->toBe(0)
        ->and(paiement(1)->method->value)->toBe('cash')
        ->and(L::dans($this->fr['org'], fn (): int => (int) app(LedgerReader::class)->accountBalance(AccountRole::Cash, new Currency('EUR'))->getAmount()))->toBe(70000);
});

it('signale les rejets, les moyens sans équivalent, les avis payés sans paiement et les écarts de solde', function (): void {
    A::lease(1);
    A::receipt(1, 1, 10, ['is_paid' => true]);
    A::receipt(2, 1, 11, ['user_announce_id' => null]);
    A::receipt(3, 1, 8, ['total' => '0.00', 'rent' => '0.00', 'charges' => '0.00']);
    A::payment(1, 1, null, '100.00', '2026-10-04', ['payment_method_id' => 5]);
    A::payment(2, 1, null, '650.00', '2026-10-04', ['payment_reason_id' => 2]);
    A::payment(3, 1, null, '50.00', '2026-10-04', ['payment_reason_id' => 3]);
    A::payment(4, 1, null, '10.00', '2026-10-04', ['user_announce_id' => null]);

    reprendre();

    expect(signalements('rejections', 'receipts', 2))->toBe(['Avis sans bail.'])
        ->and(signalements('rejections', 'receipts', 3))->toBe(['Avis à montant nul, négatif ou illisible.'])
        ->and(signalements('rejections', 'payments', 2))->toBe(['Mouvement de dépôt de garantie : non repris avec les loyers.'])
        ->and(signalements('rejections', 'payments', 3))->toBe(['Mouvement de dépôt de garantie : non repris avec les loyers.'])
        ->and(signalements('rejections', 'payments', 4))->toBe(['Paiement sans bail.'])
        ->and(signalements('anomalies', 'receipts', 1))->toContain('Avis marqué payé sans paiements suffisants : un reste dû est repris.')
        ->and(signalements('anomalies', 'payments', 1))->toContain('Moyen de paiement sans équivalent : repris au plus proche, libellé d\'origine conservé dans la note.')
        ->and(paiement(1)->method->value)->toBe('transfer')
        ->and(paiement(1)->note)->toContain('Mobile Money MTN')
        ->and(resteDu(1))->toBe(60000)
        ->and(signalements('anomalies', 'user_announce', 1))->toContain('Solde repris différent de l\'ancien calcul : ancien 550,00, repris 600,00 (EUR).');
});

it('compte les pénalités, factures et avoirs dans l\'ancien solde et signale qu\'ils ne sont pas repris', function (): void {
    foreach (['recoveries' => ['penalty_amount', 'opened_at'], 'invoices' => ['total_ttc', 'issue_date', 'status', 'cancelled_at'], 'credit_notes' => ['amount', 'settlement_type', 'created_at', 'cancelled_at']] as $table => $colonnes) {
        LegacyDatabase::table($table, function (Blueprint $t) use ($colonnes): void {
            foreach (['user_announce_id', 'deleted_at', ...$colonnes] as $colonne) {
                $t->string($colonne)->nullable();
            }
        });
    }
    A::lease(1);
    A::receipt(1, 1, 10);
    $ancien = LegacyDatabase::insert(...);
    $ancien('recoveries', ['user_announce_id' => 1, 'penalty_amount' => '30.00', 'opened_at' => '2026-10-20 00:00:00']);
    $ancien('invoices', ['user_announce_id' => 1, 'total_ttc' => '100.00', 'issue_date' => '2026-10-21', 'status' => 'issued']);
    $ancien('invoices', ['user_announce_id' => 1, 'total_ttc' => '999.00', 'issue_date' => '2026-10-21', 'status' => 'draft']);
    $ancien('credit_notes', ['user_announce_id' => 1, 'amount' => '20.00', 'settlement_type' => 'compensation', 'created_at' => '2026-10-22 00:00:00']);

    reprendre();

    expect(signalements('anomalies', 'user_announce', 1))->toContain('Solde repris différent de l\'ancien calcul : ancien 810,00, repris 700,00 (EUR).');
});

it('arrondit les francs à décimales en le signalant', function (): void {
    $bj = A::agency('BJ', 2);
    A::lease(1, ['agency_id' => 2, 'announce_id' => 20, 'announce_unit_id' => 20, 'tenant_id' => 20]);
    A::receipt(1, 1, 11, ['agency_id' => 2, 'generated_for' => 20, 'rent' => '10000.50', 'charges' => '0.00', 'total' => '10000.50']);

    reprendre();

    $echeance = L::dans($bj['org'], fn (): Installment => Installment::query()->sole());
    expect((int) $echeance->total_amount->getAmount())->toBe(10001)
        ->and(signalements('anomalies', 'receipts', 1))->toContain('Montant à décimales arrondi à la précision de la devise.')
        ->and(signalements('anomalies', 'user_announce', 1))->toContain('Solde repris différent de l\'ancien calcul : ancien 10000,50, repris 10001,00 (XOF).');
});

it('compare les soldes d\'une devise à trois décimales sans perdre de précision', function (): void {
    LegacyDatabase::table('recoveries', function (Blueprint $t): void {
        foreach (['user_announce_id', 'deleted_at', 'penalty_amount', 'opened_at'] as $colonne) {
            $t->string($colonne)->nullable();
        }
    });
    $tn = A::agency('TN', 2);

    foreach ([1, 2] as $bail) {
        $lot = 10 + $bail * 10;
        if ($bail === 2) {
            A::unit($tn['org'], $lot, 'TN');
        }
        A::lease($bail, ['agency_id' => 2, 'announce_id' => $lot, 'announce_unit_id' => $lot, 'tenant_id' => 20, 'rent' => '650.50', 'charges' => '0.00']);
        A::receipt($bail, $bail, 11, ['agency_id' => 2, 'generated_for' => 20, 'rent' => '650.50', 'charges' => '0.00', 'total' => '650.50']);
    }
    LegacyDatabase::insert('recoveries', ['user_announce_id' => 2, 'penalty_amount' => '30.00', 'opened_at' => '2026-11-02 00:00:00']);

    reprendre();

    $montants = L::dans($tn['org'], fn (): array => Installment::query()->get()->map(fn (Installment $e): string => $e->total_amount->getAmount())->all());
    expect($montants)->toBe(['650500', '650500'])
        ->and(signalements('anomalies', 'user_announce', 1))->each->not->toStartWith('Solde repris différent')
        ->and(signalements('anomalies', 'user_announce', 2))->toContain('Solde repris différent de l\'ancien calcul : ancien 680,500, repris 650,500 (TND).');
});

it('ne crée aucun doublon à la relance', function (): void {
    historiqueSimple();
    reprendre();
    $comptes = fn (): array => array_map(fn (string $t): int => DB::table($t)->count(), ['rent_schedules', 'installments', 'installment_lines', 'rent_payments', 'rent_payment_allocations', 'journal_entries', 'journal_lines']);
    $avant = $comptes();

    reprendre();

    expect($comptes())->toBe($avant)
        ->and(soldeDuBail())->toBe(119950)
        ->and(A::lastReport()['counts']['receipts → installment'])->toBe(['imported' => 0, 'existing' => 3, 'rejected' => 0]);
});
