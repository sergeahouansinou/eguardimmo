<?php

declare(strict_types=1);

use App\Modules\Listings\Models\Listing;
use App\Modules\Organizations\Enums\MemberRole;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    $this->org = C::organisation();
    $this->actingAs(C::titulaire($this->org));
    $this->lot = C::lot($this->org, C::site($this->org));
});

function annonceDuLot(string $lotId, array $corps = []): array
{
    return test()->postJson(M::url(test()->org), M::corpsAnnonce(['unit_id' => $lotId, ...$corps]))->assertCreated()->json('data');
}

it('crée une annonce attachée à un lot et expose unit_id dans le détail', function (): void {
    $annonce = annonceDuLot($this->lot->id);

    expect($annonce['unit_id'])->toBe($this->lot->id)
        ->and(C::dans($this->org, fn (): ?string => Listing::query()->findOrFail($annonce['id'])->unit_id))->toBe($this->lot->id);

    $this->getJson(M::url($this->org, "/{$annonce['id']}"))->assertOk()->assertJsonPath('data.unit_id', $this->lot->id);
    $this->getJson(M::url($this->org))->assertOk()->assertJsonPath('data.0.unit_id', $this->lot->id);
});

it('expose unit_id à null pour une annonce sans lot', function (): void {
    $annonce = $this->postJson(M::url($this->org), M::corpsAnnonce())->assertCreated()->assertJsonPath('data.unit_id', null)->json('data');

    expect($annonce)->toHaveKey('unit_id');
});

it('attache puis détache un lot par modification, et laisse le lien intact quand unit_id est absent', function (): void {
    $annonce = $this->postJson(M::url($this->org), M::corpsAnnonce())->assertCreated()->json('data');
    $url = M::url($this->org, "/{$annonce['id']}");

    $this->patchJson($url, ['lock_version' => 1, 'unit_id' => $this->lot->id])->assertOk()->assertJsonPath('data.unit_id', $this->lot->id)->assertJsonPath('data.lock_version', 2);
    $this->patchJson($url, ['lock_version' => 2, 'title' => 'Autre titre'])->assertOk()->assertJsonPath('data.unit_id', $this->lot->id);
    $this->patchJson($url, ['lock_version' => 3, 'unit_id' => null])->assertOk()->assertJsonPath('data.unit_id', null);

    expect(C::dans($this->org, fn (): ?string => Listing::query()->findOrFail($annonce['id'])->unit_id))->toBeNull();
});

it('refuse un lot inconnu ou d\'une autre organisation sans distinction', function (): void {
    $autre = C::organisation();
    $etranger = C::lot($autre, C::site($autre));
    $annonce = $this->postJson(M::url($this->org), M::corpsAnnonce())->assertCreated()->json('data');

    foreach ([$etranger->id, (string) fake()->uuid()] as $lotId) {
        $this->postJson(M::url($this->org), M::corpsAnnonce(['unit_id' => $lotId]))->assertUnprocessable()->assertJsonPath('code', 'listing_unit_invalid');
        $this->patchJson(M::url($this->org, "/{$annonce['id']}"), ['lock_version' => 1, 'unit_id' => $lotId])->assertUnprocessable()->assertJsonPath('code', 'listing_unit_invalid');
    }

    $this->postJson(M::url($this->org), M::corpsAnnonce(['unit_id' => 'pas-un-uuid']))->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    expect(C::dans($this->org, fn (): int => Listing::query()->whereNotNull('unit_id')->count()))->toBe(0);
});

it('refuse un lot archivé', function (): void {
    $archive = C::lot($this->org, C::site($this->org), attributs: ['archived_at' => now()]);

    $this->postJson(M::url($this->org), M::corpsAnnonce(['unit_id' => $archive->id]))->assertUnprocessable()->assertJsonPath('code', 'listing_unit_invalid');
});

it('refuse un second lien actif sur le même lot, puis l\'accepte après archivage de la première annonce', function (): void {
    $premiere = annonceDuLot($this->lot->id);

    $this->postJson(M::url($this->org), M::corpsAnnonce(['unit_id' => $this->lot->id]))->assertUnprocessable()->assertJsonPath('code', 'listing_unit_already_listed');

    $seconde = $this->postJson(M::url($this->org), M::corpsAnnonce())->assertCreated()->json('data');
    $this->patchJson(M::url($this->org, "/{$seconde['id']}"), ['lock_version' => 1, 'unit_id' => $this->lot->id])->assertUnprocessable()->assertJsonPath('code', 'listing_unit_already_listed');
    $this->patchJson(M::url($this->org, "/{$premiere['id']}"), ['lock_version' => 1, 'title' => 'Même lot, même annonce'])->assertOk();
    $this->patchJson(M::url($this->org, "/{$premiere['id']}"), ['lock_version' => 2, 'unit_id' => $this->lot->id])->assertOk();

    $this->postJson(M::url($this->org, "/{$premiere['id']}/archive"), ['lock_version' => 3])->assertOk();
    $this->patchJson(M::url($this->org, "/{$seconde['id']}"), ['lock_version' => 1, 'unit_id' => $this->lot->id])->assertOk()->assertJsonPath('data.unit_id', $this->lot->id);
});

it('refuse de republier une annonce archivée dont le lot a une autre annonce active', function (): void {
    $premiere = annonceDuLot($this->lot->id);
    $this->postJson(M::url($this->org, "/{$premiere['id']}/archive"), ['lock_version' => 1])->assertOk();
    annonceDuLot($this->lot->id);

    $this->postJson(M::url($this->org, "/{$premiere['id']}/publish"), ['lock_version' => 2])->assertUnprocessable()->assertJsonPath('code', 'listing_unit_already_listed');
    expect(C::dans($this->org, fn (): string => Listing::query()->findOrFail($premiere['id'])->status->value))->toBe('archived');
});

it('filtre la liste par lot pour retrouver l\'annonce d\'un lot', function (): void {
    $autreLot = C::lot($this->org, C::site($this->org));
    $liee = annonceDuLot($this->lot->id);
    annonceDuLot($autreLot->id);
    $this->postJson(M::url($this->org), M::corpsAnnonce())->assertCreated();

    expect($this->getJson(M::url($this->org).'?unit_id='.$this->lot->id)->assertOk()->json('data.*.id'))->toBe([$liee['id']]);
    $this->getJson(M::url($this->org).'?unit_id='.fake()->uuid())->assertOk()->assertJsonCount(0, 'data');
    $this->getJson(M::url($this->org).'?unit_id=pas-un-uuid')->assertUnprocessable();
    $this->getJson(M::url($this->org).'?unit_id[]='.$this->lot->id)->assertUnprocessable();
});

it('ne révèle pas l\'annonce d\'un lot d\'une autre organisation dans le filtre', function (): void {
    $autre = C::organisation();
    $lotEtranger = C::lot($autre, C::site($autre));
    M::annonce($autre, ['unit_id' => $lotEtranger->id]);

    $this->getJson(M::url($this->org).'?unit_id='.$lotEtranger->id)->assertOk()->assertJsonCount(0, 'data');
});

it('garde les contrôles d\'accès sur les routes qui portent unit_id', function (): void {
    $annonce = annonceDuLot($this->lot->id);
    $id = $annonce['id'];
    $appels = [
        ['get', M::url($this->org).'?unit_id='.$this->lot->id, []],
        ['post', M::url($this->org), M::corpsAnnonce(['unit_id' => (string) fake()->uuid()])],
        ['patch', M::url($this->org, "/{$id}"), ['lock_version' => 1, 'unit_id' => null]],
    ];

    auth()->forgetGuards();
    foreach ($appels as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertUnauthorized();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    foreach ($appels as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    foreach ($appels as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }

    expect(C::dans($this->org, fn (): ?string => Listing::query()->findOrFail($id)->unit_id))->toBe($this->lot->id);
});

it('n\'expose jamais unit_id sur les routes publiques', function (): void {
    $annonce = annonceDuLot($this->lot->id);
    $this->postJson(M::url($this->org, "/{$annonce['id']}/publish"), ['lock_version' => 1])->assertOk();

    $detail = $this->getJson("/api/v1/marketplace/listings/{$annonce['public_ref']}")->assertOk()->json('data');
    $liste = $this->getJson('/api/v1/marketplace/listings')->assertOk()->json('data');

    expect($detail)->not->toHaveKey('unit_id')
        ->and($liste)->toHaveCount(1)
        ->and($liste[0])->not->toHaveKey('unit_id')
        ->and(json_encode([$detail, $liste]))->not->toContain($this->lot->id);
});

it('range le lot en minuscules même quand le client l\'envoie en majuscules', function (): void {
    $annonce = annonceDuLot(strtoupper($this->lot->id));

    expect($annonce['unit_id'])->toBe($this->lot->id);
    $this->getJson(M::url($this->org, '?unit_id='.strtoupper($this->lot->id)))->assertOk()->assertJsonCount(1, 'data');
});

it('refuse de publier un brouillon dont le lot a été archivé depuis', function (): void {
    $annonce = annonceDuLot($this->lot->id);
    C::dans($this->org, fn (): bool => $this->lot->forceFill(['archived_at' => now()])->save());

    $this->postJson(M::url($this->org, "/{$annonce['id']}/publish"), ['lock_version' => 1])->assertUnprocessable()->assertJsonPath('code', 'listing_unit_invalid');
});
