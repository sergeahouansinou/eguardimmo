<?php

declare(strict_types=1);

use App\Modules\Leases\Models\LeaseUnit;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Properties\Models\Unit;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Recovery\RecoveryContext as X;
use Tests\Feature\Rent\RentContext as C;

beforeEach(function (): void {
    X::preparer($this);
});

/**
 * Deux baux en retard dans la même agence : le premier a trois échéances (72, 42 et 11 jours), le second une (11 jours).
 *
 * @return array<string, mixed>
 */
function deuxDettes(object $test): array
{
    $s = X::impayes($test);
    ['bail' => $second, 'locataire' => $voisin] = C::bail($s['org'], [], 20000, 0);
    C::emises($s['org'], $second, $test, '2026-11-16');
    X::basculer($test, $s['org']);

    return [...$s, 'second' => $second, 'voisin' => $voisin];
}

function lotDe(array $s, string $cle = 'bail'): Unit
{
    return L::dans($s['org'], fn () => Unit::query()->findOrFail(LeaseUnit::query()->where('lease_id', $s[$cle]->id)->value('unit_id')));
}

function requetesDe(object $test, string $url): int
{
    DB::flushQueryLog();
    DB::enableQueryLog();
    $test->getJson($url)->assertOk();
    $nombre = count(DB::getQueryLog());
    DB::disableQueryLog();

    return $nombre;
}

it('liste les dettes en cours de la plus ancienne à la plus récente avec leurs indicateurs', function (): void {
    $s = deuxDettes($this);
    $lot = lotDe($s);
    $mandant = L::partie($s['org']);
    M::actif($s['org'], $lot, $mandant);
    X::basculer($this, $s['org']);

    $reponse = $this->getJson(X::url($s['org'], '/debts'))
        ->assertOk()
        ->assertJsonCount(2, 'data')
        ->assertJsonPath('data.0.party.id', $s['locataire']->id)
        ->assertJsonPath('data.0.lease.id', $s['bail']->id)
        ->assertJsonPath('data.0.unit.id', $lot->id)
        ->assertJsonPath('data.0.mandant.party_id', $mandant->id)
        ->assertJsonPath('data.0.outstanding.amount', 210000)
        ->assertJsonPath('data.0.items', 3)
        ->assertJsonPath('data.0.oldest_due_date', '2026-09-05')
        ->assertJsonPath('data.0.days_overdue', 72)
        ->assertJsonPath('data.0.has_account', false)
        ->assertJsonPath('data.0.reminders', ['count' => 0, 'last_on' => null])
        ->assertJsonPath('data.0.next_step', 'first_reminder')
        ->assertJsonPath('data.0.case', null)
        ->assertJsonPath('meta.total', 2)
        ->assertJsonPath('meta.total_outstanding.amount', 230000)
        ->assertJsonPath('meta.tabs', ['current' => 2, 'plan' => 0, 'procedure' => 0, 'settled' => 0])
        ->assertJsonPath('meta.summary.debts', 2)
        ->assertJsonPath('meta.summary.tenants', 2)
        ->assertJsonPath('meta.summary.mandants', 1)
        ->assertJsonPath('meta.summary.total.amount', 230000)
        ->assertJsonPath('meta.summary.buckets.0', ['bucket' => '0_30', 'outstanding' => ['amount' => 90000, 'currency' => 'EUR'], 'items' => 2, 'debts' => 2])
        ->assertJsonPath('meta.summary.buckets.1', ['bucket' => '31_90', 'outstanding' => ['amount' => 140000, 'currency' => 'EUR'], 'items' => 2, 'debts' => 1])
        ->assertJsonPath('meta.summary.buckets.2.debts', 0)
        ->assertJsonPath('meta.summary.distribution.0.outstanding.amount', 0)
        ->assertJsonPath('meta.summary.distribution.1.segment', '10_19')
        ->assertJsonPath('meta.summary.distribution.1.outstanding.amount', 90000)
        ->assertJsonPath('meta.summary.distribution.3.outstanding.amount', 140000)
        ->assertJsonPath('meta.choices.mandants.0.party_id', $mandant->id);

    expect($reponse->headers->get('Cache-Control'))->toContain('no-store');
});

it('cherche et filtre par locataire, bien, mandant, ancienneté, montant et prochaine étape, puis trie et pagine', function (): void {
    $s = deuxDettes($this);
    $lot = lotDe($s);
    $mandant = L::partie($s['org']);
    M::actif($s['org'], $lot, $mandant);
    X::basculer($this, $s['org']);
    $seul = fn (string $requete, string $bail) => $this->getJson(X::url($s['org'], '/debts?'.$requete))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.lease.id', $s[$bail]->id);
    $aucun = fn (string $requete) => $this->getJson(X::url($s['org'], '/debts?'.$requete))->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.summary.debts', 2);

    $seul('q='.urlencode($s['voisin']->display_name).'&in=tenant', 'second');
    $seul('q='.urlencode($s['bail']->reference), 'bail');
    $seul('q='.urlencode($mandant->display_name).'&in=mandant', 'bail');
    $seul('q='.urlencode(lotDe($s, 'second')->reference).'&in=property', 'second');
    $seul('mandant='.$mandant->id, 'bail');
    $seul('property='.$lot->property_id.'&amount_min=100000', 'bail');
    $seul('age_min=31', 'bail');
    $seul('amount_max=20000', 'second');
    $aucun('age_max=10');
    $aucun('next_step=formal_notice');
    $aucun('last_reminder=over_30');
    $aucun('q=introuvable');
    $this->getJson(X::url($s['org'], '/debts?last_reminder=never'))->assertOk()->assertJsonCount(2, 'data');
    $seul('sort=outstanding&direction=asc&per_page=1', 'second');
    $seul('sort=outstanding&direction=asc&per_page=1&page=2', 'bail');
    $this->getJson(X::url($s['org'], '/debts?per_page=1'))->assertOk()->assertJsonPath('meta.total', 2)->assertJsonPath('meta.total_outstanding.amount', 230000);
});

it('refuse un filtre hors liste', function (string $requete): void {
    $s = X::impayes($this);

    $this->getJson(X::url($s['org'], '/debts?'.$requete))->assertUnprocessable();
})->with(['tab=tout', 'sort=iban', 'per_page=101', 'property=1', 'next_step=sms', 'last_reminder=hier', 'age_min=-1']);

it('classe les dettes en plan, en procédure et soldées, et avance la prochaine étape avec le carnet', function (): void {
    $s = deuxDettes($this);
    $dossier = X::ouvrir($this, $s['org'], $s['bail'], $s['locataire'], $s['ids'])->assertCreated()->json('data.id');
    $this->postJson(X::url($s['org'], "/cases/{$dossier}/acts"), ['type' => 'reminder', 'performed_on' => '2026-11-16'])->assertCreated();

    $this->getJson(X::url($s['org'], '/debts'))->assertOk()
        ->assertJsonPath('data.0.reminders', ['count' => 1, 'last_on' => '2026-11-16'])
        ->assertJsonPath('data.0.next_step', 'second_reminder');

    $this->postJson(X::url($s['org'], "/cases/{$dossier}/status"), ['status' => 'in_plan'])->assertOk();
    $this->getJson(X::url($s['org'], '/debts?tab=plan'))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.case.status', 'in_plan')
        ->assertJsonPath('data.0.next_step', 'follow_up')
        ->assertJsonPath('meta.tabs', ['current' => 1, 'plan' => 1, 'procedure' => 0, 'settled' => 0]);

    $this->postJson(X::url($s['org'], "/cases/{$dossier}/acts"), ['type' => 'bailiff_action', 'performed_on' => '2026-11-16'])->assertCreated();
    $this->getJson(X::url($s['org'], '/debts?tab=procedure'))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.case.procedure', true)
        ->assertJsonPath('meta.tabs', ['current' => 1, 'plan' => 0, 'procedure' => 1, 'settled' => 0]);

    $this->postJson(X::url($s['org'], "/cases/{$dossier}/status"), ['status' => 'closed'])->assertOk();
    $this->getJson(X::url($s['org'], '/debts?tab=settled'))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.case.id', $dossier)
        ->assertJsonPath('data.0.case.closed_on', '2026-11-16')
        ->assertJsonPath('data.0.outstanding.amount', 210000)
        ->assertJsonPath('data.0.days_overdue', null)
        ->assertJsonPath('data.0.next_step', null)
        ->assertJsonPath('meta.tabs', ['current' => 2, 'plan' => 0, 'procedure' => 0, 'settled' => 1]);
});

it('garde un nombre de requêtes constant quand les dettes se multiplient', function (): void {
    $s = X::impayes($this);
    $une = requetesDe($this, X::url($s['org'], '/debts'));
    $balance = requetesDe($this, X::url($s['org'], '/aged-balance'));

    foreach (range(1, 3) as $i) {
        ['bail' => $bail] = C::bail($s['org']);
        C::emises($s['org'], $bail, $this, '2026-11-16');
    }

    X::basculer($this, $s['org']);

    expect(requetesDe($this, X::url($s['org'], '/debts')))->toBeLessThanOrEqual($une)
        ->and(requetesDe($this, X::url($s['org'], '/aged-balance')))->toBeLessThanOrEqual($balance);
});

it('arrête la balance à une date passée, avec ce qui n’était pas encore échu', function (): void {
    $s = X::impayes($this);
    C::emises($s['org'], $s['bail'], $this, '2026-11-28');
    X::basculer($this, $s['org']);
    C::payer($this, $s['org'], $s['bail'], 70000, ['received_on' => '2026-11-28'])->assertCreated();

    $this->getJson(X::url($s['org'], '/aged-balance'))->assertOk()
        ->assertJsonPath('meta.as_of', '2026-11-28')
        ->assertJsonPath('data.0.outstanding.amount', 140000)
        ->assertJsonPath('data.0.not_due.amount', 70000);

    $this->travelTo(CarbonImmutable::parse('2026-12-10'));
    $this->getJson(X::url($s['org'], '/aged-balance?as_of=2026-12-01'))->assertOk()
        ->assertJsonPath('meta.as_of', '2026-12-01')
        ->assertJsonPath('data.0.outstanding.amount', 140000)
        ->assertJsonPath('data.0.not_due.amount', 70000)
        ->assertJsonPath('data.0.last_payment_on', '2026-11-28')
        ->assertJsonPath('meta.not_due.amount', 70000);
    $this->getJson(X::url($s['org'], '/aged-balance?as_of=2026-11-20'))->assertOk()
        ->assertJsonPath('data.0.outstanding.amount', 210000)
        ->assertJsonPath('data.0.not_due.amount', 0)
        ->assertJsonPath('data.0.days_overdue', 76)
        ->assertJsonPath('data.0.last_payment_on', null);

    $this->getJson(X::url($s['org'], '/aged-balance?as_of=2026-12-11'))->assertUnprocessable();
    $this->getJson(X::url($s['org'], '/aged-balance?as_of=hier'))->assertUnprocessable();
});

it('compte les factures à la date d’arrêté, échues ou non', function (): void {
    $s = X::impayes($this);
    X::facturer($this, $s['org'], $s['bail'], $s['locataire']);
    X::basculer($this, $s['org']);

    $this->getJson(X::url($s['org'], '/aged-balance?as_of=2026-10-05'))->assertOk()
        ->assertJsonPath('data.0.outstanding.amount', 70000)
        ->assertJsonPath('data.0.not_due.amount', 12000);
    $this->getJson(X::url($s['org'], '/aged-balance?as_of=2026-10-20'))->assertOk()
        ->assertJsonPath('data.0.outstanding.amount', 152000)
        ->assertJsonPath('data.0.items', 3)
        ->assertJsonPath('data.0.not_due.amount', 0);
});

it('ouvre la lecture des dettes au comptable et ne montre jamais celles d’une autre organisation', function (): void {
    $s = X::impayes($this);
    $etrangere = X::impayes($this, nom: 'Agence du Phare');
    X::basculer($this, $s['org']);

    $this->actingAs(L::membre($s['org'], MemberRole::Accountant))
        ->getJson(X::url($s['org'], '/debts'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.party.id', $s['locataire']->id);

    X::basculer($this, $s['org']);
    app()->forgetInstance(CurrentOrganization::class);
    $this->getJson(X::url($etrangere['org'], '/debts'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);
    $this->getJson(X::url($s['org'], '/debts'))->assertUnauthorized();
});
