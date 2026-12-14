<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
use App\Modules\Subscriptions\Models\Subscription;
use App\Shared\Tenancy\AcrossOrganizations;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Mail;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Subscriptions\QuotaContext as Q;

beforeEach(function (): void {
    Mail::fake();
    Carbon::setTestNow(Carbon::parse('2026-12-12 10:00:00', 'UTC'));
    Q::demarrer();
    $this->org = Q::organisation();
    $this->url = "/api/v1/org/{$this->org->id}/subscription";
});

afterEach(function (): void {
    Carbon::setTestNow();
});

it('donne à tout membre la formule, le statut et la fin d’essai de son organisation', function (MemberRole $role): void {
    $membre = L::membre($this->org, $role);
    activerDeuxFacteurs($membre);

    $this->actingAs($membre)->getJson($this->url)
        ->assertOk()
        ->assertExactJson(['data' => [
            'plan' => ['code' => 'free', 'name' => 'Gratuit'],
            'status' => 'trialing',
            'trial_ends_at' => '2026-12-27T10:00:00+00:00',
            'current_period_start' => null,
            'current_period_end' => null,
            'currency' => 'EUR',
            'billing_interval' => null,
            'cancel_at_period_end' => false,
            'paid' => false,
        ]]);
})->with([MemberRole::Owner, MemberRole::Admin, MemberRole::Manager, MemberRole::Accountant]);

it('suit le statut réel de l’abonnement', function (): void {
    Q::gratuit($this->org);

    $this->actingAs(L::titulaire($this->org))->getJson($this->url)
        ->assertOk()->assertJsonPath('data.status', SubscriptionStatus::Free->value)->assertJsonPath('data.plan.code', 'free');
});

it('sert les bornes de la période en cours', function (): void {
    AcrossOrganizations::query(Subscription::class)->where('organization_id', $this->org->id)->update(['current_period_start' => '2026-11-13 00:00:00', 'current_period_end' => '2027-11-13 00:00:00']);

    $this->actingAs(L::titulaire($this->org))->getJson($this->url)
        ->assertOk()
        ->assertJsonPath('data.current_period_start', '2026-11-13T00:00:00+00:00')
        ->assertJsonPath('data.current_period_end', '2027-11-13T00:00:00+00:00');
});

it('répond 404 subscription_not_found pour une organisation sans abonnement', function (): void {
    Q::sansAbonnement($this->org);

    $this->actingAs(L::titulaire($this->org))->getJson($this->url)
        ->assertNotFound()->assertJsonPath('code', 'subscription_not_found');
});

it('protège l’abonnement : 401 sans session, 404 pour le membre d’une autre organisation', function (): void {
    $this->getJson($this->url)->assertUnauthorized();

    $this->actingAs(L::titulaire(Q::organisation()))->getJson($this->url)
        ->assertNotFound()->assertJsonPath('code', 'organization_not_found');
});

it('ne laisse pas une organisation lire l’abonnement d’une autre par son identifiant', function (): void {
    $autre = Q::organisation();
    AcrossOrganizations::query(Subscription::class)->where('organization_id', $autre->id)->update(['status' => SubscriptionStatus::Active]);

    $this->actingAs(L::titulaire($this->org))->getJson($this->url)
        ->assertOk()->assertJsonPath('data.status', 'trialing');
});
