<?php

declare(strict_types=1);

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\ReportTarget;
use App\Modules\Listings\Models\ListingReport;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Carbon;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Carbon::setTestNow('2026-12-21 09:00:00');
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org);
    $this->moi = M::voyageur();
    $this->url = "/api/v1/marketplace/listings/{$this->annonce->public_ref}/reports";
});

afterEach(fn () => Carbon::setTestNow());

it('enregistre un signalement ouvert et renvoie un accusé sans détail', function (): void {
    $this->actingAs($this->moi);

    $reponse = $this->postJson($this->url, ['target' => 'listing', 'reason' => 'scam', 'details' => '  Photos volées.  '])->assertCreated();

    $enBase = ListingReport::query()->firstOrFail();
    expect($reponse->json())->toBe(['data' => [
        'id' => $enBase->id,
        'target' => 'listing',
        'reason' => 'scam',
        'created_at' => '2026-12-21T09:00:00+00:00',
    ]])
        ->and($enBase->listing_id)->toBe($this->annonce->id)->and($enBase->user_id)->toBe($this->moi->id)
        ->and($enBase->target)->toBe(ReportTarget::Listing)->and($enBase->reason)->toBe(ReportReason::Scam)
        ->and($enBase->details)->toBe('Photos volées.')->and($enBase->status)->toBe(ReportStatus::Open);
});

it('accepte chaque motif et chaque cible, détails facultatifs sauf pour « other »', function (): void {
    $this->actingAs($this->moi);

    foreach (['scam', 'duplicate_or_off_topic', 'misleading', 'offensive_or_illegal', 'already_published'] as $i => $motif) {
        $annonce = M::annonce($this->org);
        $this->postJson("/api/v1/marketplace/listings/{$annonce->public_ref}/reports", ['target' => $i % 2 === 0 ? 'listing' : 'agency', 'reason' => $motif])->assertCreated()->assertJsonPath('data.reason', $motif);
    }
    $this->postJson($this->url, ['target' => 'agency', 'reason' => 'other', 'details' => 'Agence injoignable.'])->assertCreated()->assertJsonPath('data.target', 'agency');

    expect(ListingReport::query()->count())->toBe(6)->and(ListingReport::query()->whereNull('details')->count())->toBe(5);
});

it('exige un compte vérifié et refuse le jeton opérateur', function (): void {
    $corps = ['target' => 'listing', 'reason' => 'scam'];
    $this->postJson($this->url, $corps)->assertUnauthorized();

    $this->actingAs(User::factory()->unverified()->create());
    $this->postJson($this->url, $corps)->assertForbidden()->assertJsonPath('code', 'email_unverified');

    $operateur = $this->moi->createToken('console', ['operator'])->plainTextToken;
    app('auth')->forgetGuards();
    $this->withToken($operateur)->postJson($this->url, $corps)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    expect(ListingReport::query()->count())->toBe(0);
});

it('répond 404 pour une annonce inconnue, mal formée, en brouillon ou archivée', function (): void {
    $brouillon = M::annonce($this->org, [], ListingStatus::Draft);
    $archivee = M::annonce($this->org, [], ListingStatus::Archived);
    $this->actingAs($this->moi);

    foreach (['aaaaaaaaaaaa', 'pas-une-ref', $brouillon->public_ref, $archivee->public_ref, $brouillon->id] as $ref) {
        $this->postJson("/api/v1/marketplace/listings/{$ref}/reports", ['target' => 'listing', 'reason' => 'scam'])->assertNotFound();
    }
    $this->postJson("/api/v1/marketplace/listings/{$brouillon->public_ref}/reports", ['target' => 'listing', 'reason' => 'scam'])->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    expect(ListingReport::query()->count())->toBe(0);
});

it('refuse à un membre de l\'organisation de signaler sa propre annonce', function (): void {
    $corps = ['target' => 'listing', 'reason' => 'scam'];
    $this->actingAs(C::titulaire($this->org))->postJson($this->url, $corps)->assertForbidden()->assertJsonPath('code', 'report_forbidden');
    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->postJson($this->url, $corps)->assertForbidden()->assertJsonPath('code', 'report_forbidden');

    expect(ListingReport::query()->count())->toBe(0);
    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->postJson($this->url, $corps)->assertCreated();
});

it('refuse un second signalement du même compte, sur la même annonce et la même cible', function (): void {
    $this->actingAs($this->moi);
    $this->postJson($this->url, ['target' => 'listing', 'reason' => 'scam', 'details' => 'Premier'])->assertCreated();

    $this->postJson($this->url, ['target' => 'listing', 'reason' => 'misleading'])->assertConflict()->assertJsonPath('code', 'report_already_submitted');

    expect(ListingReport::query()->count())->toBe(1)->and(ListingReport::query()->firstOrFail()->details)->toBe('Premier');
    $this->postJson($this->url, ['target' => 'agency', 'reason' => 'scam'])->assertCreated();
    $this->actingAs(M::voyageur())->postJson($this->url, ['target' => 'listing', 'reason' => 'scam'])->assertCreated();
    $this->actingAs($this->moi)->postJson('/api/v1/marketplace/listings/'.M::annonce($this->org)->public_ref.'/reports', ['target' => 'listing', 'reason' => 'scam'])->assertCreated();
});

it('valide le corps en liste blanche', function (array $corps, string $champ): void {
    $this->actingAs($this->moi);

    $this->postJson($this->url, $corps)->assertUnprocessable()->assertJsonValidationErrors($champ);

    expect(ListingReport::query()->count())->toBe(0);
})->with([
    'motif inconnu' => [['target' => 'listing', 'reason' => 'spam'], 'reason'],
    'motif absent' => [['target' => 'listing'], 'reason'],
    'cible inconnue' => [['target' => 'owner', 'reason' => 'scam'], 'target'],
    'cible absente' => [['reason' => 'scam'], 'target'],
    'cible en tableau' => [['target' => ['listing'], 'reason' => 'scam'], 'target'],
    'other sans détails' => [['target' => 'listing', 'reason' => 'other'], 'details'],
    'other avec détails vides' => [['target' => 'listing', 'reason' => 'other', 'details' => '   '], 'details'],
    'détails trop longs' => [['target' => 'listing', 'reason' => 'scam', 'details' => 'a'.str_repeat('é', 1000)], 'details'],
    'balises' => [['target' => 'listing', 'reason' => 'scam', 'details' => 'voir <script>alert(1)</script>'], 'details'],
    'caractère de contrôle' => [['target' => 'listing', 'reason' => 'scam', 'details' => "texte\x00caché"], 'details'],
    'détails en tableau' => [['target' => 'listing', 'reason' => 'scam', 'details' => ['x']], 'details'],
]);

it('accepte des détails de 1000 caractères et ignore statut, compte et annonce envoyés par le client', function (): void {
    $this->actingAs($this->moi);
    $autre = M::voyageur();

    $this->postJson($this->url, ['target' => 'listing', 'reason' => 'other', 'details' => str_repeat('é', 1000), 'status' => 'dismissed', 'user_id' => $autre->id, 'listing_id' => (string) fake()->uuid(), 'id' => (string) fake()->uuid()])->assertCreated();

    $signalement = ListingReport::query()->firstOrFail();
    expect($signalement->status)->toBe(ReportStatus::Open)->and($signalement->user_id)->toBe($this->moi->id)
        ->and($signalement->listing_id)->toBe($this->annonce->id)->and(mb_strlen((string) $signalement->details))->toBe(1000);
});

it('limite les signalements à dix par heure et par compte', function (): void {
    $this->actingAs($this->moi);

    foreach (range(1, 10) as $_) {
        $annonce = M::annonce($this->org);
        $this->postJson("/api/v1/marketplace/listings/{$annonce->public_ref}/reports", ['target' => 'listing', 'reason' => 'scam'])->assertCreated();
    }

    $this->postJson($this->url, ['target' => 'listing', 'reason' => 'scam'])->assertTooManyRequests();
});

it('efface les détails des signalements d\'un compte supprimé et garde le reste', function (): void {
    $autre = M::voyageur();
    foreach ([$this->moi, $autre] as $compte) {
        ListingReport::factory()->create(['listing_id' => $this->annonce->id, 'user_id' => $compte->id, 'reason' => ReportReason::Other, 'details' => 'Texte personnel']);
    }

    AccountDeleted::dispatch($this->moi->id);

    $siens = ListingReport::query()->where('user_id', $this->moi->id)->firstOrFail();
    $autres = ListingReport::query()->where('user_id', $autre->id)->firstOrFail();
    expect($siens->details)->toBeNull()->and($siens->reason)->toBe(ReportReason::Other)->and($siens->status)->toBe(ReportStatus::Open)
        ->and($autres->details)->toBe('Texte personnel');
});

it('ne renvoie jamais les détails d\'un signalement par une route publique ou voyageur', function (): void {
    $this->actingAs($this->moi);
    $this->postJson($this->url, ['target' => 'listing', 'reason' => 'other', 'details' => 'DETAIL-SECRET-4821'])->assertCreated();
    $ref = $this->annonce->public_ref;
    $pages = ["/api/v1/marketplace/listings/{$ref}", '/api/v1/marketplace/listings', "/api/v1/marketplace/listings/{$ref}/reviews", "/api/v1/marketplace/listings/{$ref}/reviews/mine", '/api/v1/marketplace/favorites'];

    foreach ([true, false] as $connecte) {
        $connecte ? $this->actingAs($this->moi) : auth()->forgetGuards();
        foreach ($pages as $page) {
            expect($this->getJson($page)->getContent())->not->toContain('DETAIL-SECRET-4821')->not->toContain('"status":"open"');
        }
    }

    C::changerDeCompte($this, C::titulaire($this->org));
    foreach ([M::url($this->org), M::url($this->org, "/{$this->annonce->id}"), M::url($this->org, '/leads')] as $page) {
        expect($this->getJson($page)->assertOk()->getContent())->not->toContain('DETAIL-SECRET-4821');
    }
});
