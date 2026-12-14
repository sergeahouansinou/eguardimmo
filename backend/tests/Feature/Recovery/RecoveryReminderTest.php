<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Notifications\Models\Notification;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Recovery\Events\RecoveryReminderRequested;
use App\Modules\Recovery\Models\RecoveryAct;
use App\Modules\Recovery\Models\RecoveryReminder;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Event;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Recovery\RecoveryContext as X;
use Tests\Feature\Tenant\TenantRentContext as T;

beforeEach(function (): void {
    X::preparer($this);
});

function avecCompte(array $s): User
{
    $compte = User::factory()->create();
    T::rattacher($s['org'], $s['locataire'], $compte);

    return $compte;
}

function relancer(object $test, array $s, ?array $cibles = null, ?string $cle = 'relance-novembre-1'): TestResponse
{
    $cibles ??= [['lease_id' => $s['bail']->id, 'party_id' => $s['locataire']->id]];

    return $test->postJson(X::url($s['org'], '/reminders'), ['targets' => $cibles], $cle === null ? [] : ['Idempotency-Key' => $cle]);
}

it('notifie le locataire, trace la relance au carnet du dossier et au journal d’audit', function (): void {
    $s = X::impayes($this);
    $compte = avecCompte($s);
    $dossier = X::ouvrir($this, $s['org'], $s['bail'], $s['locataire'], $s['ids'])->assertCreated()->json('data.id');

    relancer($this, $s)
        ->assertCreated()
        ->assertExactJson([
            'data' => [['lease_id' => $s['bail']->id, 'party_id' => $s['locataire']->id, 'status' => 'queued', 'reminded_on' => '2026-11-16', 'case_id' => $dossier]],
            'meta' => ['queued' => 1, 'already_reminded' => 0, 'no_account' => 0, 'nothing_due' => 0],
        ]);

    L::dans($s['org'], function () use ($compte): void {
        $relance = RecoveryReminder::query()->sole();

        expect((int) $relance->amount_due->getAmount())->toBe(210000)
            ->and($relance->due_date->toDateString())->toBe('2026-09-05')
            ->and(RecoveryAct::query()->where('type', 'reminder')->count())->toBe(1)
            ->and(Notification::query()->where('type', NotificationType::TenantReminderRentUnpaid->value)->where('user_id', $compte->id)->sole()->dedup_key)->toBe("recovery_reminder:{$relance->id}")
            ->and(AuditLog::query()->where('action', 'recovery.reminder.sent')->count())->toBe(1);
    });

    $this->getJson(X::url($s['org'], '/debts'))->assertOk()
        ->assertJsonPath('data.0.has_account', true)
        ->assertJsonPath('data.0.reminders', ['count' => 1, 'last_on' => '2026-11-16'])
        ->assertJsonPath('data.0.next_step', 'second_reminder');
});

it('trace la relance sans dossier et compte la suivante comme deuxième', function (): void {
    $s = X::impayes($this);
    avecCompte($s);
    X::basculer($this, $s['org']);
    relancer($this, $s)->assertCreated()->assertJsonPath('data.0.case_id', null);

    $this->travelTo(CarbonImmutable::parse('2026-11-17 09:00:00'));
    relancer($this, $s, cle: 'relance-novembre-2')->assertCreated()->assertJsonPath('data.0.status', 'queued');

    $this->getJson(X::url($s['org'], '/debts'))->assertOk()
        ->assertJsonPath('data.0.reminders', ['count' => 2, 'last_on' => '2026-11-17'])
        ->assertJsonPath('data.0.next_step', 'formal_notice');
});

it('rejoue la même clé sans rien renvoyer et refuse la clé sur une autre sélection', function (): void {
    Event::fake([RecoveryReminderRequested::class]);
    $s = X::impayes($this);
    avecCompte($s);
    X::basculer($this, $s['org']);

    $premiere = relancer($this, $s)->assertCreated();
    relancer($this, $s)->assertOk()->assertExactJson($premiere->json());
    relancer($this, $s, [['lease_id' => $s['bail']->id, 'party_id' => fake()->uuid()]])->assertStatus(409)->assertJsonPath('code', 'recovery_idempotency_key_reused');
    relancer($this, $s, cle: 'relance-novembre-bis')->assertCreated()->assertJsonPath('data.0.status', 'already_reminded')->assertJsonPath('meta.queued', 0);

    Event::assertDispatchedTimes(RecoveryReminderRequested::class, 1);
    expect(L::dans($s['org'], fn () => RecoveryReminder::query()->count()))->toBe(1);
});

it('n’écrit rien pour un locataire sans compte ni pour une cible sans somme échue', function (): void {
    Event::fake([RecoveryReminderRequested::class]);
    $s = X::impayes($this);
    $autre = X::impayes($this, nom: 'Agence du Phare');
    X::basculer($this, $s['org']);

    relancer($this, $s, [
        ['lease_id' => $s['bail']->id, 'party_id' => $s['locataire']->id],
        ['lease_id' => $autre['bail']->id, 'party_id' => $autre['locataire']->id],
    ])->assertCreated()
        ->assertJsonPath('data.0.status', 'no_account')
        ->assertJsonPath('data.1.status', 'nothing_due')
        ->assertJsonPath('meta.queued', 0);

    Event::assertNotDispatched(RecoveryReminderRequested::class);
    expect(L::dans($s['org'], fn () => RecoveryReminder::query()->count()))->toBe(0)
        ->and(L::dans($autre['org'], fn () => RecoveryReminder::query()->count()))->toBe(0);
});

it('ne relance ni le bail ni le locataire d’une autre organisation, même mêlés aux siens', function (): void {
    Event::fake([RecoveryReminderRequested::class]);
    $s = X::impayes($this);
    $autre = X::impayes($this, nom: 'Agence du Phare');
    avecCompte($s);
    avecCompte($autre);
    X::basculer($this, $s['org']);

    relancer($this, $s, [
        ['lease_id' => $autre['bail']->id, 'party_id' => $autre['locataire']->id],
        ['lease_id' => $autre['bail']->id, 'party_id' => $s['locataire']->id],
        ['lease_id' => $s['bail']->id, 'party_id' => $autre['locataire']->id],
    ])->assertCreated()
        ->assertJsonPath('data.*.status', ['nothing_due', 'nothing_due', 'nothing_due'])
        ->assertJsonPath('meta.queued', 0);

    Event::assertNotDispatched(RecoveryReminderRequested::class);

    foreach ([$s['org'], $autre['org']] as $org) {
        expect(L::dans($org, fn () => [
            RecoveryReminder::query()->count(),
            Notification::query()->where('type', NotificationType::TenantReminderRentUnpaid->value)->count(),
        ]))->toBe([0, 0]);
    }
});

it('exige la clé d’idempotence et une sélection bien formée', function (): void {
    $s = X::impayes($this);

    relancer($this, $s, cle: null)->assertUnprocessable()->assertJsonPath('code', 'recovery_idempotency_key_required');
    relancer($this, $s, [])->assertUnprocessable();
    relancer($this, $s, [['lease_id' => 'x', 'party_id' => 'y']])->assertUnprocessable();
    relancer($this, $s, [['lease_id' => $s['bail']->id, 'party_id' => $s['locataire']->id, 'amount' => 1]])->assertUnprocessable();
});

it('refuse la relance sans session, au comptable et sur une autre organisation', function (): void {
    $s = X::impayes($this);
    $etrangere = X::impayes($this, nom: 'Agence du Phare');
    X::basculer($this, $s['org']);
    $comptable = L::membre($s['org'], MemberRole::Accountant);
    activerDeuxFacteurs($comptable);

    $this->actingAs($comptable);
    relancer($this, $s)->assertForbidden();

    X::basculer($this, $s['org']);
    app()->forgetInstance(CurrentOrganization::class);
    relancer($this, [...$s, 'org' => $etrangere['org']])->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);
    relancer($this, $s)->assertUnauthorized();
});
