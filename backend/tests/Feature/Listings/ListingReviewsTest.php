<?php

declare(strict_types=1);

use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\ReviewStatus;
use App\Modules\Listings\Models\ListingReview;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Carbon;
use Tests\Feature\Bookings\BookingsContext as B;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Carbon::setTestNow('2026-12-21 09:00:00');
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org);
    $this->moi = M::voyageur();
    $this->base = "/api/v1/marketplace/listings/{$this->annonce->public_ref}/reviews";
});

afterEach(fn () => Carbon::setTestNow());

/**
 * @param  array<string, mixed>  $attributs
 */
function avisPour(object $annonce, array $attributs = []): ListingReview
{
    static $minutes = 0;
    $minutes++;

    return ListingReview::factory()->create([
        'listing_id' => $annonce->id,
        'user_id' => User::factory()->create()->id,
        'created_at' => Carbon::parse('2026-12-01 10:00:00')->addMinutes($minutes),
        ...$attributs,
    ]);
}

it('liste publiquement les avis publiés, avec le résumé, sans compte ni donnée personnelle', function (): void {
    $marie = User::factory()->create(['name' => 'Marie Lambert', 'email' => 'marie.secrete@example.test']);
    $avis = avisPour($this->annonce, ['user_id' => $marie->id, 'rating' => 5, 'comment' => 'Très bien.', 'verified_stay' => true]);
    avisPour($this->annonce, ['rating' => 4, 'created_at' => Carbon::parse('2026-11-01 10:00:00')]);
    avisPour($this->annonce, ['rating' => 3, 'created_at' => Carbon::parse('2026-11-02 10:00:00')]);

    $reponse = $this->getJson($this->base)->assertOk();

    expect($reponse->json('data.0'))->toBe([
        'id' => $avis->id,
        'author_name' => 'Marie L.',
        'rating' => 5,
        'comment' => 'Très bien.',
        'verified_stay' => true,
        'created_at' => $avis->created_at->toIso8601String(),
    ])
        ->and($reponse->json('meta'))->toEqual([
            'next_cursor' => null,
            'summary' => ['average' => 4.0, 'count' => 3, 'distribution' => ['5' => 1, '4' => 1, '3' => 1, '2' => 0, '1' => 0]],
        ]);

    $corps = $reponse->getContent();
    foreach (['marie.secrete', 'Lambert', $marie->id, 'status', 'user_id'] as $interdit) {
        expect($corps)->not->toContain($interdit);
    }
});

it('arrondit la moyenne à une décimale et la donne à null sans avis', function (): void {
    $this->getJson($this->base)->assertOk()->assertExactJson([
        'data' => [],
        'meta' => ['next_cursor' => null, 'summary' => ['average' => null, 'count' => 0, 'distribution' => ['5' => 0, '4' => 0, '3' => 0, '2' => 0, '1' => 0]]],
    ]);

    foreach ([5, 4, 4] as $note) {
        avisPour($this->annonce, ['rating' => $note]);
    }

    $this->getJson($this->base)->assertOk()->assertJsonPath('meta.summary.average', 4.3)->assertJsonPath('meta.summary.count', 3);
});

it('ne liste ni ne compte les avis en attente ou refusés, ni ceux d\'une autre annonce', function (): void {
    avisPour($this->annonce, ['rating' => 5]);
    avisPour($this->annonce, ['rating' => 1, 'status' => ReviewStatus::Pending]);
    avisPour($this->annonce, ['rating' => 1, 'status' => ReviewStatus::Rejected]);
    avisPour(M::annonce($this->org), ['rating' => 2]);

    $reponse = $this->getJson($this->base)->assertOk();

    expect($reponse->json('data'))->toHaveCount(1)
        ->and($reponse->json('meta.summary'))->toEqual(['average' => 5.0, 'count' => 1, 'distribution' => ['5' => 1, '4' => 0, '3' => 0, '2' => 0, '1' => 0]]);
});

it('filtre par note sans changer le résumé : 3 regroupe les notes de 3 et moins', function (): void {
    foreach ([5, 5, 4, 3, 2, 1] as $note) {
        avisPour($this->annonce, ['rating' => $note]);
    }
    $notes = fn (string $requete): array => $this->getJson("{$this->base}?{$requete}")->assertOk()->json('data.*.rating');

    expect($notes('rating=5'))->toBe([5, 5])
        ->and($notes('rating=4'))->toBe([4])
        ->and($notes('rating=3'))->toBe([1, 2, 3])
        ->and($this->getJson("{$this->base}?rating=3")->json('meta.summary.count'))->toBe(6);
});

it('trie du plus récent ou de la meilleure note, puis du plus récent', function (): void {
    $a = avisPour($this->annonce, ['rating' => 3]);
    $b = avisPour($this->annonce, ['rating' => 5]);
    $c = avisPour($this->annonce, ['rating' => 4]);
    $d = avisPour($this->annonce, ['rating' => 5]);
    $ids = fn (string $requete): array => $this->getJson("{$this->base}?{$requete}")->assertOk()->json('data.*.id');

    expect($ids(''))->toBe([$d->id, $c->id, $b->id, $a->id])
        ->and($ids('sort=recent'))->toBe([$d->id, $c->id, $b->id, $a->id])
        ->and($ids('sort=top'))->toBe([$d->id, $b->id, $c->id, $a->id]);
});

it('pagine par curseur dans les deux tris, sans trou ni doublon', function (string $tri): void {
    foreach ([3, 5, 4, 5, 2] as $note) {
        avisPour($this->annonce, ['rating' => $note]);
    }
    $attendu = $this->getJson("{$this->base}?sort={$tri}&per_page=50")->json('data.*.id');

    $p1 = $this->getJson("{$this->base}?sort={$tri}&per_page=2")->assertOk();
    $p2 = $this->getJson("{$this->base}?sort={$tri}&per_page=2&cursor=".$p1->json('meta.next_cursor'))->assertOk();
    $p3 = $this->getJson("{$this->base}?sort={$tri}&per_page=2&cursor=".$p2->json('meta.next_cursor'))->assertOk();

    expect([...$p1->json('data.*.id'), ...$p2->json('data.*.id'), ...$p3->json('data.*.id')])->toBe($attendu)
        ->and($p1->json('meta.next_cursor'))->not->toBeNull()
        ->and($p3->json('meta.next_cursor'))->toBeNull()
        ->and($p3->json('meta.summary.count'))->toBe(5);
})->with(['recent', 'top']);

it('refuse les paramètres hors liste blanche et un curseur d\'un autre tri', function (): void {
    avisPour($this->annonce);
    avisPour($this->annonce);
    $curseur = $this->getJson("{$this->base}?per_page=1")->json('meta.next_cursor');

    foreach (['per_page=0', 'per_page=51', 'rating=2', 'rating=6', 'rating=abc', 'sort=oldest', 'cursor=zzz', "sort=top&cursor={$curseur}"] as $requete) {
        $this->getJson("{$this->base}?{$requete}")->assertUnprocessable();
    }
    $this->getJson("{$this->base}?per_page=50")->assertOk();
});

it('répond 404 pour une annonce inconnue, mal formée ou non publiée, sur les trois routes', function (): void {
    $brouillon = M::annonce($this->org, [], ListingStatus::Draft);
    $archivee = M::annonce($this->org, [], ListingStatus::Archived);
    $this->actingAs($this->moi);

    foreach (['aaaaaaaaaaaa', 'pas-une-ref', $brouillon->public_ref, $archivee->public_ref, $brouillon->id] as $ref) {
        $url = "/api/v1/marketplace/listings/{$ref}/reviews";
        $this->getJson($url)->assertNotFound();
        $this->getJson("{$url}/mine")->assertNotFound();
        $this->postJson($url, ['rating' => 5])->assertNotFound();
    }
    expect(ListingReview::query()->count())->toBe(0);
});

it('exige un compte vérifié et refuse le jeton opérateur pour lire et déposer son avis', function (): void {
    $this->getJson("{$this->base}/mine")->assertUnauthorized();
    $this->postJson($this->base, ['rating' => 5])->assertUnauthorized();

    $this->actingAs(User::factory()->unverified()->create());
    $this->getJson("{$this->base}/mine")->assertForbidden()->assertJsonPath('code', 'email_unverified');
    $this->postJson($this->base, ['rating' => 5])->assertForbidden()->assertJsonPath('code', 'email_unverified');

    $operateur = $this->moi->createToken('console', ['operator'])->plainTextToken;
    app('auth')->forgetGuards();
    $this->withToken($operateur)->getJson("{$this->base}/mine")->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    app('auth')->forgetGuards();
    $this->withToken($operateur)->postJson($this->base, ['rating' => 5])->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    expect(ListingReview::query()->count())->toBe(0);
});

it('dépose un avis sans séjour terminé : en attente, non vérifié, absent de la liste publique', function (): void {
    $this->moi->forceFill(['name' => 'Jeanne Dupont'])->save();
    $this->actingAs($this->moi);

    $reponse = $this->postJson($this->base, ['rating' => 4, 'comment' => '  Joli quartier.  '])->assertCreated();

    $enBase = ListingReview::query()->firstOrFail();
    expect($reponse->json('data'))->toBe([
        'id' => $enBase->id,
        'author_name' => 'Jeanne D.',
        'rating' => 4,
        'comment' => 'Joli quartier.',
        'verified_stay' => false,
        'created_at' => '2026-12-21T09:00:00+00:00',
        'status' => 'pending',
    ])
        ->and($enBase->listing_id)->toBe($this->annonce->id)->and($enBase->user_id)->toBe($this->moi->id)
        ->and($enBase->status)->toBe(ReviewStatus::Pending);

    $this->getJson($this->base)->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.summary.count', 0);
    $this->getJson("{$this->base}/mine")->assertOk()->assertJsonPath('data.id', $enBase->id)->assertJsonPath('data.status', 'pending');
});

it('publie l\'avis et le marque séjour vérifié quand le compte a un séjour terminé sur cette annonce', function (): void {
    B::reservation($this->org, $this->annonce, $this->moi->id, ['status' => BookingStatus::Completed]);
    $this->actingAs($this->moi);

    $this->postJson($this->base, ['rating' => 5])->assertCreated()
        ->assertJsonPath('data.status', 'published')->assertJsonPath('data.verified_stay', true)->assertJsonPath('data.comment', null);

    $this->getJson($this->base)->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.verified_stay', true)->assertJsonPath('meta.summary.count', 1);
});

it('ne vérifie pas le séjour d\'une réservation non terminée, d\'un autre compte ou d\'une autre annonce', function (): void {
    $autreAnnonce = M::annonce($this->org);
    B::reservation($this->org, $this->annonce, $this->moi->id, ['status' => BookingStatus::Confirmed]);
    B::reservation($this->org, $this->annonce, $this->moi->id, ['status' => BookingStatus::Cancelled]);
    B::reservation($this->org, $this->annonce, M::voyageur()->id, ['status' => BookingStatus::Completed]);
    B::reservation($this->org, $autreAnnonce, $this->moi->id, ['status' => BookingStatus::Completed]);

    $this->actingAs($this->moi)->postJson($this->base, ['rating' => 5])->assertCreated()
        ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.verified_stay', false);
});

it('refuse un second avis du même compte sur la même annonce, sans modifier le premier', function (): void {
    $this->actingAs($this->moi);
    $this->postJson($this->base, ['rating' => 2, 'comment' => 'Premier'])->assertCreated();

    $this->postJson($this->base, ['rating' => 5, 'comment' => 'Second'])->assertConflict()->assertJsonPath('code', 'review_already_submitted');

    $avis = ListingReview::query()->get();
    expect($avis)->toHaveCount(1)->and($avis[0]->rating)->toBe(2)->and($avis[0]->comment)->toBe('Premier');
    $this->actingAs(M::voyageur())->postJson($this->base, ['rating' => 5])->assertCreated();
});

it('refuse à un membre de l\'organisation de noter sa propre annonce', function (): void {
    $this->actingAs(C::titulaire($this->org))->postJson($this->base, ['rating' => 5])->assertForbidden()->assertJsonPath('code', 'review_forbidden');
    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    $this->postJson($this->base, ['rating' => 5])->assertForbidden()->assertJsonPath('code', 'review_forbidden');

    expect(ListingReview::query()->count())->toBe(0);
    $autreOrg = C::organisation();
    C::changerDeCompte($this, C::titulaire($autreOrg));
    $this->postJson($this->base, ['rating' => 5])->assertCreated();
});

it('valide le corps en liste blanche et ignore statut, séjour vérifié et compte envoyés par le client', function (): void {
    $this->actingAs($this->moi);

    foreach ([[], ['rating' => 0], ['rating' => 6], ['rating' => 'bon'], ['rating' => 4.5], ['rating' => 5, 'comment' => str_repeat('a', 1001)], ['rating' => 5, 'comment' => 'Super <b>séjour</b>'], ['rating' => 5, 'comment' => "Texte\x00caché"], ['rating' => 5, 'comment' => ['x']]] as $corps) {
        $this->postJson($this->base, $corps)->assertUnprocessable();
    }
    expect(ListingReview::query()->count())->toBe(0);

    $autre = M::voyageur();
    $this->postJson($this->base, ['rating' => 3, 'comment' => str_repeat('é', 1000), 'status' => 'published', 'verified_stay' => true, 'user_id' => $autre->id, 'listing_id' => (string) fake()->uuid(), 'id' => (string) fake()->uuid()])->assertCreated();

    $avis = ListingReview::query()->firstOrFail();
    expect($avis->status)->toBe(ReviewStatus::Pending)->and($avis->verified_stay)->toBeFalse()
        ->and($avis->user_id)->toBe($this->moi->id)->and($avis->listing_id)->toBe($this->annonce->id);
});

it('lit son propre avis : 404 review_not_found sans avis, jamais celui d\'un autre compte', function (): void {
    $autre = M::voyageur();
    avisPour($this->annonce, ['user_id' => $autre->id, 'rating' => 1]);
    $this->actingAs($this->moi);

    $this->getJson("{$this->base}/mine")->assertNotFound()->assertJsonPath('code', 'review_not_found');

    avisPour($this->annonce, ['user_id' => $this->moi->id, 'rating' => 4, 'status' => ReviewStatus::Rejected]);
    $this->getJson("{$this->base}/mine")->assertOk()->assertJsonPath('data.rating', 4)->assertJsonPath('data.status', 'rejected');
});

it('limite les dépôts d\'avis à dix par heure et par compte', function (): void {
    $this->actingAs($this->moi);

    foreach (range(1, 10) as $_) {
        $annonce = M::annonce($this->org);
        $this->postJson("/api/v1/marketplace/listings/{$annonce->public_ref}/reviews", ['rating' => 5])->assertCreated();
    }

    $this->postJson("/api/v1/marketplace/listings/{$this->annonce->public_ref}/reviews", ['rating' => 5])->assertTooManyRequests();
});

it('efface le texte des avis d\'un compte supprimé, garde la note et affiche Voyageur', function (): void {
    $this->moi->forceFill(['name' => 'Jeanne Dupont'])->save();
    avisPour($this->annonce, ['user_id' => $this->moi->id, 'rating' => 4, 'comment' => 'Texte personnel']);
    $autre = avisPour($this->annonce, ['rating' => 5, 'comment' => 'Autre texte']);

    AccountDeleted::dispatch($this->moi->id);
    $this->moi->delete();

    $liste = collect($this->getJson($this->base)->assertOk()->json('data'))->keyBy('rating');
    expect($liste[4]['comment'])->toBeNull()->and($liste[4]['author_name'])->toBe('Voyageur')
        ->and($liste[5]['comment'])->toBe('Autre texte')
        ->and($this->getJson($this->base)->json('meta.summary.count'))->toBe(2)
        ->and($autre->fresh()?->comment)->toBe('Autre texte');
});
