<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\ListingLead;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org);
    $this->moi = M::voyageur();
    $this->autre = M::voyageur();
    $this->url = '/api/v1/marketplace/visit-requests';
});

function demande(object $test, string $userId, array $attributs = []): ListingLead
{
    return C::dans($test->org, fn (): ListingLead => ListingLead::query()->create([
        'listing_id' => $test->annonce->id,
        'user_id' => $userId,
        'requested_slot' => 'Samedi matin',
        'message' => 'Bonjour, je souhaite visiter.',
        'status' => LeadStatus::New,
        ...$attributs,
    ]));
}

it('exige un compte connecté et un e-mail vérifié', function (): void {
    $this->getJson($this->url)->assertUnauthorized();
    $this->actingAs(User::factory()->unverified()->create())->getJson($this->url)->assertForbidden()->assertJsonPath('code', 'email_unverified');
});

it('rend l\'historique du compte avec un résumé de l\'annonce, sans identifiant ni organisation', function (): void {
    $demande = demande($this, $this->moi->id, ['status' => LeadStatus::Answered, 'answered_at' => now()]);
    $this->actingAs($this->moi);

    $reponse = $this->getJson($this->url)->assertOk();

    expect($reponse->json('data.0'))->toMatchArray([
        'id' => $demande->id,
        'status' => 'answered',
        'requested_slot' => 'Samedi matin',
        'message' => 'Bonjour, je souhaite visiter.',
    ])
        ->and($reponse->json('data.0.listing.ref'))->toBe($this->annonce->public_ref)
        ->and($reponse->json('data.0.listing.title'))->toBe($this->annonce->title)
        ->and($reponse->json('data.0.listing.price'))->toBe(['amount' => $this->annonce->price_minor, 'currency' => 'EUR'])
        ->and($reponse->json('data.0.listing.price_unit'))->toBe($this->annonce->price_unit->value)
        ->and($reponse->json('data.0.listing.available'))->toBeTrue()
        ->and($reponse->json('data.0.answered_at'))->not->toBeNull()
        ->and($reponse->json('meta'))->toBe(['has_more' => false, 'next_cursor' => null]);
    expect($reponse->getContent())->not->toContain($this->org->id)->not->toContain($this->annonce->id);
});

it('ne rend jamais la demande d\'un autre compte', function (): void {
    demande($this, $this->autre->id, ['message' => 'Message privé d\'un autre voyageur']);
    $miennes = demande($this, $this->moi->id);

    $reponse = $this->actingAs($this->moi)->getJson($this->url)->assertOk();

    expect($reponse->json('data.*.id'))->toBe([$miennes->id])->and($reponse->getContent())->not->toContain('Message privé');
});

it('garde la demande quand l\'annonce a été archivée, marquée indisponible et sans photo', function (): void {
    demande($this, $this->moi->id);
    C::dans($this->org, fn () => $this->annonce->forceFill(['status' => ListingStatus::Archived])->save());

    $reponse = $this->actingAs($this->moi)->getJson($this->url)->assertOk();

    expect($reponse->json('data.0.listing.available'))->toBeFalse()->and($reponse->json('data.0.listing.cover_url'))->toBeNull();
});

it('pagine par curseur, la plus récente d\'abord, et refuse un curseur invalide', function (): void {
    $ids = [demande($this, $this->moi->id)->id, demande($this, $this->moi->id)->id, demande($this, $this->moi->id)->id];
    $this->actingAs($this->moi);

    $p1 = $this->getJson($this->url.'?per_page=2')->assertOk();
    $p2 = $this->getJson($this->url.'?per_page=2&cursor='.$p1->json('meta.next_cursor'))->assertOk();

    expect([...$p1->json('data.*.id'), ...$p2->json('data.*.id')])->toBe(array_reverse($ids))
        ->and($p1->json('meta.has_more'))->toBeTrue()
        ->and($p2->json('meta.has_more'))->toBeFalse();
    $this->getJson($this->url.'?cursor=zzz')->assertUnprocessable();
    $this->getJson($this->url.'?per_page=101')->assertUnprocessable();
});

it('limite les lectures à 60 par minute et par compte', function (): void {
    $this->actingAs($this->moi);

    foreach (range(1, 60) as $_) {
        $this->getJson($this->url)->assertOk();
    }

    $this->getJson($this->url)->assertTooManyRequests()->assertJsonPath('code', 'too_many_requests');
    $this->actingAs($this->autre)->getJson($this->url)->assertOk();
});
