<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingLead;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Str;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo('2026-12-01 10:00:00');
    M::semer();
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org, ['title' => 'Studio des Canuts']);
    $this->voyageur = User::factory()->create(['name' => 'Awa Koffi', 'email' => 'awa.koffi@example.com']);
    $this->actingAs(C::titulaire($this->org));
});

function creerDemande(object $test, array $attributs = [], ?Listing $annonce = null): ListingLead
{
    return C::dans($test->org, fn (): ListingLead => ListingLead::query()->forceCreate([
        'listing_id' => ($annonce ?? $test->annonce)->id,
        'user_id' => $test->voyageur->id,
        'requested_slot' => 'Samedi matin',
        'message' => 'Bonjour, je souhaite visiter.',
        'status' => 'new',
        ...$attributs,
    ]));
}

it('exige un jeton et le rôle owner, admin ou manager, dans l\'organisation de la demande', function (): void {
    $demande = creerDemande($this);
    $routes = [
        ['get', M::url($this->org, '/leads')],
        ['get', M::url($this->org, "/leads/{$demande->id}")],
        ['post', M::url($this->org, "/leads/{$demande->id}/answer")],
    ];

    auth()->forgetGuards();
    foreach ($routes as [$methode, $url]) {
        $this->json($methode, $url)->assertUnauthorized();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    foreach ($routes as [$methode, $url]) {
        $this->json($methode, $url)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    foreach ($routes as [$methode, $url]) {
        $this->json($methode, $url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    $this->getJson(M::url($this->org, '/leads'))->assertOk();
});

it('liste les demandes récentes d\'abord, avec la forme du contrat et sans coordonnée du voyageur', function (): void {
    $ancienne = creerDemande($this, ['message' => null]);
    $this->travelTo('2026-12-02 10:00:00');
    $recente = creerDemande($this, ['requested_slot' => 'Dimanche']);

    $reponse = $this->getJson(M::url($this->org, '/leads'))->assertOk();

    expect(array_column($reponse->json('data'), 'id'))->toBe([$recente->id, $ancienne->id])
        ->and($reponse->json('meta'))->toBe(['has_more' => false, 'next_cursor' => null])
        ->and($reponse->json('data.0'))->toBe([
            'id' => $recente->id,
            'status' => 'new',
            'source' => 'app',
            'listing' => [
                'id' => $this->annonce->id,
                'public_ref' => $this->annonce->public_ref,
                'title' => 'Studio des Canuts',
                'status' => 'published',
                'city' => 'Lyon',
                'price' => ['amount' => $this->annonce->price_minor, 'currency' => $this->annonce->currency],
                'price_unit' => $this->annonce->price_unit->value,
            ],
            'requested_slot' => 'Dimanche',
            'message' => 'Bonjour, je souhaite visiter.',
            'created_at' => '2026-12-02T10:00:00+00:00',
            'answered_at' => null,
            'event_id' => null,
            'requester' => ['display_name' => 'Awa K.', 'email' => null, 'phone' => null],
        ])
        ->and($reponse->json('data.1.message'))->toBeNull();

    foreach (['awa.koffi', 'example.com', $this->voyageur->id, '"user_id"', '"phone":"', '"email":"'] as $interdit) {
        expect($reponse->getContent())->not->toContain($interdit);
    }
});

it('réduit le nom du compte au prénom et à l\'initiale, et nomme un compte supprimé', function (): void {
    $seul = User::factory()->create(['name' => 'Fatou']);
    $long = User::factory()->create(['name' => 'jean-pierre de la tour']);
    $supprime = User::factory()->create(['name' => 'Ancien Voyageur']);
    $demandes = [
        creerDemande($this, ['user_id' => $seul->id]),
        creerDemande($this, ['user_id' => $long->id]),
        creerDemande($this, ['user_id' => $supprime->id]),
    ];
    $supprime->delete();

    $noms = collect($this->getJson(M::url($this->org, '/leads'))->assertOk()->json('data'))->mapWithKeys(fn (array $d): array => [$d['id'] => $d['requester']['display_name']]);

    expect($noms[$demandes[0]->id])->toBe('Fatou')
        ->and($noms[$demandes[1]->id])->toBe('jean-pierre T.')
        ->and($noms[$demandes[2]->id])->toBe('Compte supprimé');
});

it('filtre par statut et par annonce', function (): void {
    $autreAnnonce = M::annonce($this->org, ['title' => 'Maison à Vaise']);
    $nouvelle = creerDemande($this);
    $traitee = creerDemande($this, ['status' => 'answered', 'answered_at' => '2026-12-01 11:00:00']);
    $ailleurs = creerDemande($this, [], $autreAnnonce);

    $ids = fn (string $requete): array => array_column($this->getJson(M::url($this->org, "/leads{$requete}"))->assertOk()->json('data'), 'id');

    expect($ids('?status=new'))->toEqualCanonicalizing([$nouvelle->id, $ailleurs->id])
        ->and($ids('?status=answered'))->toBe([$traitee->id])
        ->and($ids("?listing_id={$autreAnnonce->id}"))->toBe([$ailleurs->id])
        ->and($ids("?listing_id={$this->annonce->id}&status=new"))->toBe([$nouvelle->id])
        ->and($ids('?listing_id='.Str::uuid7()))->toBe([]);

    foreach (['?status=autre', '?listing_id=abc', '?per_page=0', '?per_page=101', '?cursor=pas-un-curseur'] as $invalide) {
        $this->getJson(M::url($this->org, "/leads{$invalide}"))->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    }
});

it('pagine par curseur sans perdre ni répéter de demande', function (): void {
    $creees = [];
    foreach (range(1, 5) as $n) {
        $this->travelTo("2026-12-0{$n} 10:00:00");
        $creees[] = creerDemande($this, ['requested_slot' => "Créneau {$n}"])->id;
    }

    $page1 = $this->getJson(M::url($this->org, '/leads?per_page=2'))->assertOk();
    expect($page1->json('meta.has_more'))->toBeTrue()->and($page1->json('meta.next_cursor'))->toBeString();
    $page2 = $this->getJson(M::url($this->org, '/leads?per_page=2&cursor='.urlencode($page1->json('meta.next_cursor'))))->assertOk();
    $page3 = $this->getJson(M::url($this->org, '/leads?per_page=2&cursor='.urlencode($page2->json('meta.next_cursor'))))->assertOk();

    expect([...array_column($page1->json('data'), 'id'), ...array_column($page2->json('data'), 'id'), ...array_column($page3->json('data'), 'id')])->toBe(array_reverse($creees))
        ->and($page3->json('meta'))->toBe(['has_more' => false, 'next_cursor' => null]);
});

it('ne montre jamais la demande d\'une autre organisation', function (): void {
    $autre = C::organisation();
    $annonceEtrangere = M::annonce($autre);
    $etrangere = C::dans($autre, fn (): ListingLead => ListingLead::query()->forceCreate([
        'listing_id' => $annonceEtrangere->id, 'user_id' => $this->voyageur->id, 'requested_slot' => 'Lundi', 'message' => null, 'status' => 'new',
    ]));
    $mienne = creerDemande($this);

    expect(array_column($this->getJson(M::url($this->org, '/leads'))->assertOk()->json('data'), 'id'))->toBe([$mienne->id]);
    $this->getJson(M::url($this->org, "/leads/{$etrangere->id}"))->assertNotFound()->assertJsonPath('code', 'lead_not_found');
    $this->postJson(M::url($this->org, "/leads/{$etrangere->id}/answer"))->assertNotFound()->assertJsonPath('code', 'lead_not_found');
    $this->getJson(M::url($this->org, '/leads/pas-un-uuid'))->assertNotFound()->assertJsonPath('code', 'lead_not_found');
    $this->getJson(M::url($this->org, '/leads/'.Str::uuid7()))->assertNotFound()->assertJsonPath('code', 'lead_not_found');
    expect(C::dans($autre, fn (): LeadStatus => ListingLead::query()->findOrFail($etrangere->id)->status))->toBe(LeadStatus::New);
});

it('lit le détail d\'une demande', function (): void {
    $demande = creerDemande($this);

    $this->getJson(M::url($this->org, "/leads/{$demande->id}"))->assertOk()
        ->assertJsonPath('data.id', $demande->id)->assertJsonPath('data.requester.display_name', 'Awa K.')->assertJsonPath('data.listing.title', 'Studio des Canuts');
});

it('ne confond pas la route des demandes avec celle d\'une annonce', function (): void {
    $this->getJson(M::url($this->org, '/leads'))->assertOk()->assertJsonStructure(['data', 'meta' => ['has_more', 'next_cursor']]);
    $this->getJson(M::url($this->org, "/{$this->annonce->id}"))->assertOk()->assertJsonPath('data.id', $this->annonce->id);
});

it('marque la demande comme traitée, avec la date et la visite planifiée', function (): void {
    $demande = creerDemande($this);
    $evenement = (string) Str::uuid7();
    $this->travelTo('2026-12-03 14:30:00');

    $this->postJson(M::url($this->org, "/leads/{$demande->id}/answer"), ['event_id' => $evenement])->assertOk()
        ->assertJsonPath('data.status', 'answered')->assertJsonPath('data.answered_at', '2026-12-03T14:30:00+00:00')->assertJsonPath('data.event_id', $evenement)
        ->assertJsonPath('data.requester.display_name', 'Awa K.');

    $enBase = C::dans($this->org, fn (): ListingLead => ListingLead::query()->findOrFail($demande->id));
    expect($enBase->status)->toBe(LeadStatus::Answered)->and($enBase->event_id)->toBe($evenement);
    expect(array_column($this->getJson(M::url($this->org, '/leads?status=new'))->assertOk()->json('data'), 'id'))->toBe([]);
});

it('accepte un corps vide et reste idempotent', function (): void {
    $demande = creerDemande($this);
    $url = M::url($this->org, "/leads/{$demande->id}/answer");
    $this->travelTo('2026-12-03 14:30:00');

    $premier = $this->postJson($url)->assertOk()->assertJsonPath('data.status', 'answered')->assertJsonPath('data.event_id', null)->json('data');
    $this->travelTo('2026-12-04 09:00:00');
    $second = $this->postJson($url, ['event_id' => null])->assertOk()->json('data');

    expect($second)->toBe($premier)->and($second['answered_at'])->toBe('2026-12-03T14:30:00+00:00');
});

it('rattache la visite planifiée à une demande déjà traitée, une seule fois', function (): void {
    $demande = creerDemande($this);
    $url = M::url($this->org, "/leads/{$demande->id}/answer");
    $premier = (string) Str::uuid7();

    $this->postJson($url)->assertOk();
    $this->postJson($url, ['event_id' => $premier])->assertOk()->assertJsonPath('data.event_id', $premier);
    $this->postJson($url, ['event_id' => (string) Str::uuid7()])->assertOk()->assertJsonPath('data.event_id', $premier);
});

it('refuse un identifiant d\'événement invalide et ne lit ni statut ni date du client', function (): void {
    $demande = creerDemande($this);
    $url = M::url($this->org, "/leads/{$demande->id}/answer");

    $this->postJson($url, ['event_id' => 'abc'])->assertUnprocessable()->assertJsonValidationErrors(['event_id']);
    $this->postJson($url, ['status' => 'new', 'answered_at' => '2020-01-01 00:00:00', 'user_id' => (string) Str::uuid7(), 'organization_id' => (string) Str::uuid7()])->assertOk();

    $enBase = C::dans($this->org, fn (): ListingLead => ListingLead::query()->findOrFail($demande->id));
    expect($enBase->status)->toBe(LeadStatus::Answered)
        ->and($enBase->answered_at?->toDateString())->toBe('2026-12-01')
        ->and($enBase->user_id)->toBe($this->voyageur->id)
        ->and($enBase->organization_id)->toBe($this->org->id);
});

it('journalise le traitement sans message ni créneau en clair', function (): void {
    $demande = creerDemande($this, ['message' => 'Secret du voyageur', 'requested_slot' => 'Créneau secret']);
    $this->postJson(M::url($this->org, "/leads/{$demande->id}/answer"))->assertOk();

    $journal = json_encode(AuditLog::query()->where('subject_id', $demande->id)->get()->toArray(), JSON_THROW_ON_ERROR);

    expect($journal)->toContain('answered')->not->toContain('Secret du voyageur')->not->toContain('Créneau secret');
});
