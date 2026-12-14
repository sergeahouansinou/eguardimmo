<?php

declare(strict_types=1);

use App\Modules\Messaging\Enums\MessageSide;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Properties\Models\Unit;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext;
use Tests\Feature\Messaging\MessagingContext as M;
use Tests\Feature\Owner\OwnerContext as O;
use Tests\Feature\Tenant\TenantContext as T;

beforeEach(function (): void {
    Storage::fake('documents');
    Storage::fake('local');
    L::semer();
    $this->travelTo(CarbonImmutable::parse('2026-11-10 09:00:00'));
    $this->org = T::organisation();
    $this->titulaire = L::titulaire($this->org);
    $this->equipe = L::membre($this->org, MemberRole::Manager);
    $this->locataire = T::locataire($this->org);
    $this->mandant = O::proprietaire($this->org);
    $this->url = "/api/v1/org/{$this->org->id}/conversations/external";
});

function boite(mixed $test, string $requete = ''): mixed
{
    return O::comme($test, $test->titulaire)->getJson("{$test->url}{$requete}");
}

function jeuDeFils(mixed $test): array
{
    $locataire = M::filLocataire($test->org, $test->equipe, $test->locataire, 'Quittance de novembre');
    $test->travelTo(CarbonImmutable::parse('2026-11-10 10:00:00'));
    M::repondre($test->org, $test->locataire['user'], $locataire, 'Merci, et le dépôt ?', MessageSide::Tenant);
    $test->travelTo(CarbonImmutable::parse('2026-11-10 13:00:00'));
    M::repondre($test->org, $test->equipe, $locataire, 'Il vous sera rendu.');
    $test->travelTo(CarbonImmutable::parse('2026-11-11 09:00:00'));
    M::repondre($test->org, $test->locataire['user'], $locataire, 'Quand exactement ?', MessageSide::Tenant);
    $mandant = M::filMandant($test->org, $test->equipe, $test->mandant['party']->id, 'Relevé de gestion');
    $test->travelTo(CarbonImmutable::parse('2026-11-19 10:00:00'));

    return [$locataire, $mandant];
}

it('réunit les fils locataire et mandant avec onglets et indicateurs', function (): void {
    [$locataire, $mandant] = jeuDeFils($this);

    $reponse = boite($this)->assertOk()
        ->assertJsonPath('data.*.id', [$mandant->id, $locataire->id])
        ->assertJsonPath('data.0.kind', 'owner')
        ->assertJsonPath('data.0.party.id', $this->mandant['party']->id)
        ->assertJsonPath('data.1.party_type', 'individual')
        ->assertJsonPath('data.1.lease.id', $this->locataire['lease']->id)
        ->assertJsonPath('meta.total', 2)
        ->assertJsonPath('meta.tabs', ['all' => 2, 'unread' => 2, 'owner' => 1, 'tenant' => 1])
        ->assertJsonPath('meta.kpis.unread', ['total' => 2, 'tenant' => 1, 'owner' => 1])
        ->assertJsonPath('meta.kpis.stale.count', 1)
        ->assertJsonPath('meta.kpis.stale.oldest.conversation_id', $locataire->id)
        ->assertJsonPath('meta.kpis.stale.oldest.lease.id', $this->locataire['lease']->id)
        ->assertJsonPath('meta.kpis.response_time', ['average_minutes' => 180, 'replies_count' => 1, 'window_days' => 30]);

    expect($reponse->json('meta.kpis.stale.oldest.party_name'))->toBe($this->locataire['party']->display_name);
});

it('filtre par onglet, recherche et mandant', function (): void {
    [$locataire, $mandant] = jeuDeFils($this);
    $ids = fn (string $requete): array => boite($this, $requete)->assertOk()->json('data.*.id');

    expect($ids('?tab=tenant'))->toBe([$locataire->id])
        ->and($ids('?tab=owner'))->toBe([$mandant->id])
        ->and($ids('?tab=unread'))->toBe([$mandant->id, $locataire->id])
        ->and($ids('?q=relev%C3%A9'))->toBe([$mandant->id])
        ->and($ids('?q='.urlencode($this->locataire['party']->display_name)))->toBe([$locataire->id])
        ->and($ids('?q=introuvable'))->toBe([])
        ->and($ids("?mandant={$this->mandant['party']->id}"))->toContain($mandant->id)
        ->and($ids('?mandant=0199f5d2-0000-7000-8000-000000000001'))->toBe([]);

    boite($this, '?per_page=1&page=2')->assertOk()->assertJsonPath('data.*.id', [$locataire->id])->assertJsonPath('meta.last_page', 2);
});

it('rattache un fil locataire au mandant qui gère son lot', function (): void {
    [$locataire] = jeuDeFils($this);
    $lot = L::dans($this->org, fn (): Unit => Unit::query()->findOrFail($this->locataire['lease']->units()->firstOrFail()->unit_id));
    MandatesContext::actif($this->org, $lot, $this->mandant['party']);

    expect(boite($this, "?mandant={$this->mandant['party']->id}&tab=tenant")->assertOk()->json('data.*.id'))->toBe([$locataire->id]);
});

it('garde les droits de lecture : comptable refusé, autre organisation introuvable, anonyme refusé', function (): void {
    jeuDeFils($this);
    $comptable = L::membre($this->org, MemberRole::Accountant);
    activerDeuxFacteurs($comptable);

    O::comme($this, $comptable)->getJson($this->url)->assertForbidden();
    O::comme($this, $this->equipe)->getJson($this->url)->assertOk()->assertJsonPath('meta.tabs.unread', 1);
    $autre = T::organisation();
    O::comme($this, L::titulaire($autre))->getJson($this->url)->assertNotFound();
    O::comme($this, L::titulaire($autre))->getJson("/api/v1/org/{$autre->id}/conversations/external")->assertOk()->assertJsonPath('data', [])->assertJsonPath('meta.kpis.stale.count', 0);
    O::comme($this, null)->getJson($this->url)->assertUnauthorized();
});

it('refuse un onglet, un mandant ou une page hors format', function (string $requete, string $champ): void {
    boite($this, $requete)->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([['?tab=internal', 'tab'], ['?mandant=abc', 'mandant'], ['?page=0', 'page'], ['?per_page=101', 'per_page']]);

it('lit la boîte en un nombre de requêtes constant', function (): void {
    jeuDeFils($this);
    $mesurer = function (): int {
        O::comme($this, $this->titulaire);
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson($this->url)->assertOk();
        $total = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $total;
    };
    $mesurer();
    $avant = $mesurer();

    foreach (range(1, 5) as $i) {
        M::filLocataire($this->org, $this->equipe, T::locataire($this->org), "Sujet {$i}");
    }

    expect($mesurer())->toBe($avant);
});

it('rend les pièces jointes du fil sur la fiche', function (): void {
    [$locataire] = jeuDeFils($this);
    $message = DB::table('conversation_messages')->where('conversation_id', $locataire->id)->orderBy('sent_at')->first();
    DB::table('conversation_attachments')->insert([
        'id' => '0199f5d2-0000-7000-8000-00000000000a', 'organization_id' => $this->org->id, 'conversation_message_id' => $message->id,
        'original_name' => 'quittance.pdf', 'mime_type' => 'application/pdf', 'size_bytes' => 2048, 'scan_status' => 'clean', 'created_at' => now(), 'updated_at' => now(),
    ]);

    O::comme($this, $this->titulaire)->getJson("/api/v1/org/{$this->org->id}/conversations/{$locataire->id}")->assertOk()
        ->assertJsonPath('data.attachments.0.name', 'quittance.pdf')
        ->assertJsonPath('data.attachments.0.size_bytes', 2048)
        ->assertJsonCount(1, 'data.attachments');
});
