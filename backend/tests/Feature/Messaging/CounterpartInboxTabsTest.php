<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Messaging\Models\Conversation;
use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Messaging\MessagingContext as M;
use Tests\Feature\Tenant\TenantContext as T;

beforeEach(function (): void {
    Storage::fake('documents');
    Storage::fake('local');
    L::semer();
    $this->travelTo(CarbonImmutable::parse('2026-11-16 10:00:00'));
    $this->org = T::organisation();
    $this->equipe = L::membre($this->org, MemberRole::Manager);
    $this->moi = T::locataire($this->org);
});

function filsParOnglet(mixed $test, ?User $compte, string $onglet): array
{
    $ids = T::comme($test, $compte)->getJson("/api/v1/tenant/conversations?tab={$onglet}")->assertOk()->json('data.*.id');

    return collect($ids)->sort()->values()->all();
}

function troisFils(mixed $test): array
{
    $aRepondre = M::filLocataire($test->org, $test->equipe, $test->moi, 'À répondre');
    $envoye = M::filLocataire($test->org, $test->equipe, $test->moi, 'Envoyé');
    $archive = M::filLocataire($test->org, $test->equipe, $test->moi, 'Archivé');

    $test->travelTo(CarbonImmutable::parse('2026-11-16 10:05:00'));
    T::comme($test, $test->moi['user'])->postJson("/api/v1/tenant/conversations/{$envoye->id}/messages", ['body' => 'Je vous écris.', 'client_id' => M::cle()])->assertCreated();
    T::comme($test, $test->moi['user'])->patchJson("/api/v1/tenant/conversations/{$archive->id}", ['archived' => true])->assertOk();

    return [$aRepondre->id, $envoye->id, $archive->id];
}

it('filtre la boîte du locataire par onglet', function (): void {
    [$aRepondre, $envoye, $archive] = troisFils($this);

    expect(filsParOnglet($this, $this->moi['user'], 'all'))->toBe(collect([$aRepondre, $envoye])->sort()->values()->all())
        ->and(filsParOnglet($this, $this->moi['user'], 'awaiting'))->toBe([$aRepondre])
        ->and(filsParOnglet($this, $this->moi['user'], 'sent'))->toBe([$envoye])
        ->and(filsParOnglet($this, $this->moi['user'], 'archived'))->toBe([$archive])
        ->and(filsParOnglet($this, $this->moi['user'], 'unread'))->toBe([$aRepondre]);
});

it('garde le comportement sans onglet et avec l\'ancien filtre unread', function (): void {
    [$aRepondre, $envoye] = troisFils($this);

    $sansOnglet = T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/conversations')->assertOk()->json('data.*.id');
    $nonLus = T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/conversations?unread=1')->assertOk()->json('data.*.id');

    expect(collect($sansOnglet)->sort()->values()->all())->toBe(collect([$aRepondre, $envoye])->sort()->values()->all())
        ->and($nonLus)->toBe([$aRepondre]);
});

it('refuse un onglet inconnu', function (): void {
    T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/conversations?tab=tout')->assertUnprocessable()->assertJsonValidationErrors(['tab']);
});

it('ne montre jamais les fils d\'un autre locataire dans un onglet', function (): void {
    troisFils($this);
    $ailleurs = T::organisation('Agence Ailleurs');
    $etranger = T::locataire($ailleurs);

    foreach (['all', 'awaiting', 'sent', 'archived', 'unread'] as $onglet) {
        expect(filsParOnglet($this, $etranger['user'], $onglet))->toBe([]);
    }
    expect(Conversation::query()->withoutGlobalScopes()->count())->toBe(3);
});

it('refuse la liste par onglet sans jeton et sans profil locataire', function (): void {
    T::comme($this, null);
    $this->getJson('/api/v1/tenant/conversations?tab=sent')->assertUnauthorized();

    T::comme($this, User::factory()->create())->getJson('/api/v1/tenant/conversations?tab=sent')->assertForbidden();
});
