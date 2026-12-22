<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\LeadSource;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Events\VisitRequested;
use App\Modules\Listings\Models\ListingLead;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Str;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo('2026-12-01 10:00:00');
    M::semer();
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org, ['title' => 'Studio des Canuts', 'price_minor' => 85000, 'currency' => 'EUR']);
    $this->moi = C::titulaire($this->org);
    $this->actingAs($this->moi);
    $this->url = M::url($this->org, '/leads');
    $this->corps = [
        'listing_id' => $this->annonce->id,
        'name' => 'Marie Dupont',
        'email' => 'marie.dupont@example.com',
        'phone' => '+33 6 12 34 56 78',
        'source' => 'phone',
        'requested_slot' => 'Jeudi 14 h',
        'message' => 'Appel reçu ce matin.',
    ];
});

function demandeAgence(object $test, array $attributs = []): ListingLead
{
    return C::dans($test->org, fn (): ListingLead => ListingLead::query()->forceCreate([
        'listing_id' => $test->annonce->id,
        'user_id' => null,
        'prospect_name' => 'Marie Dupont',
        'prospect_email' => 'marie.dupont@example.com',
        'prospect_phone' => '0612345678',
        'source' => 'walk_in',
        'created_by' => $test->moi->id,
        'requested_slot' => 'Jeudi',
        'message' => null,
        'status' => 'new',
        ...$attributs,
    ]));
}

function demandeMarketplace(object $test, array $attributs = []): ListingLead
{
    $voyageur = User::factory()->create(['name' => 'Awa Koffi', 'email' => 'awa.koffi.'.Str::lower(Str::random(6)).'@example.com']);

    return C::dans($test->org, fn (): ListingLead => ListingLead::query()->forceCreate([
        'listing_id' => $test->annonce->id,
        'user_id' => $voyageur->id,
        'requested_slot' => 'Samedi matin',
        'message' => 'Bonjour',
        'status' => 'new',
        ...$attributs,
    ]));
}

it('crée un lead saisi par l\'agence : 201, JSON exact et ligne en base fixée par le serveur', function (): void {
    Event::fake([VisitRequested::class]);

    $reponse = $this->postJson($this->url, $this->corps)->assertCreated();

    $id = $reponse->json('data.id');
    expect($reponse->json())->toBe(['data' => [
        'id' => $id,
        'status' => 'new',
        'source' => 'phone',
        'listing' => [
            'id' => $this->annonce->id,
            'public_ref' => $this->annonce->public_ref,
            'title' => 'Studio des Canuts',
            'status' => 'published',
            'city' => 'Lyon',
            'price' => ['amount' => 85000, 'currency' => 'EUR'],
            'price_unit' => $this->annonce->price_unit->value,
        ],
        'requested_slot' => 'Jeudi 14 h',
        'message' => 'Appel reçu ce matin.',
        'created_at' => '2026-12-01T10:00:00+00:00',
        'answered_at' => null,
        'event_id' => null,
        'requester' => ['display_name' => 'Marie Dupont', 'email' => 'marie.dupont@example.com', 'phone' => '+33 6 12 34 56 78'],
    ]]);

    $enBase = C::dans($this->org, fn (): ListingLead => ListingLead::query()->findOrFail($id));
    expect($enBase->organization_id)->toBe($this->org->id)
        ->and($enBase->created_by)->toBe($this->moi->id)
        ->and($enBase->user_id)->toBeNull()
        ->and($enBase->status)->toBe(LeadStatus::New)
        ->and($enBase->source)->toBe(LeadSource::Phone)
        ->and($enBase->prospect_name)->toBe('Marie Dupont')
        ->and($enBase->listing_id)->toBe($this->annonce->id);
    Event::assertNotDispatched(VisitRequested::class);
});

it('accepte un lead sans téléphone ni message, et nettoie les espaces', function (): void {
    $reponse = $this->postJson($this->url, [
        'listing_id' => $this->annonce->id, 'name' => '  Jean Petit  ', 'email' => 'jean@example.com', 'source' => 'website', 'requested_slot' => '  Demain  ',
    ])->assertCreated();

    expect($reponse->json('data.requester'))->toBe(['display_name' => 'Jean Petit', 'email' => 'jean@example.com', 'phone' => null])
        ->and($reponse->json('data.requested_slot'))->toBe('Demain')
        ->and($reponse->json('data.message'))->toBeNull();
});

it('valide le corps en liste blanche', function (array $corps, string $champ): void {
    $this->postJson($this->url, [...$this->corps, ...$corps])->assertUnprocessable()->assertJsonValidationErrors([$champ]);
    expect(DB::table('listing_leads')->count())->toBe(0);
})->with([
    'nom vide' => [['name' => ''], 'name'],
    'nom trop long' => [['name' => str_repeat('a', 121)], 'name'],
    'e-mail invalide' => [['email' => 'pas-un-email'], 'email'],
    'e-mail absent' => [['email' => null], 'email'],
    'créneau vide' => [['requested_slot' => ''], 'requested_slot'],
    'source inconnue' => [['source' => 'carrier_pigeon'], 'source'],
    'source absente' => [['source' => null], 'source'],
    'source réservée à l\'application' => [['source' => 'app'], 'source'],
    'message trop long' => [['message' => str_repeat('a', 1001)], 'message'],
    'téléphone trop long' => [['phone' => str_repeat('1', 31)], 'phone'],
    'listing_id non uuid' => [['listing_id' => 'abc'], 'listing_id'],
    'listing_id absent' => [['listing_id' => null], 'listing_id'],
]);

it('renvoie 404 pour une annonce d\'une autre organisation ou inconnue', function (): void {
    $autre = C::organisation();
    $etrangere = M::annonce($autre);

    $this->postJson($this->url, [...$this->corps, 'listing_id' => $etrangere->id])->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    $this->postJson($this->url, [...$this->corps, 'listing_id' => (string) Str::uuid7()])->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    expect(DB::table('listing_leads')->count())->toBe(0);
});

it('renvoie 409 pour une annonce archivée', function (): void {
    $archivee = M::annonce($this->org, [], ListingStatus::Archived);

    $this->postJson($this->url, [...$this->corps, 'listing_id' => $archivee->id])->assertConflict()->assertJsonPath('code', 'listing_archived');
    expect(DB::table('listing_leads')->count())->toBe(0);
});

it('accepte une annonce brouillon', function (): void {
    $brouillon = M::annonce($this->org, [], ListingStatus::Draft);

    $this->postJson($this->url, [...$this->corps, 'listing_id' => $brouillon->id])->assertCreated()->assertJsonPath('data.listing.status', 'draft');
});

it('exige un jeton et le rôle owner, admin ou manager', function (): void {
    auth()->forgetGuards();
    $this->postJson($this->url, $this->corps)->assertUnauthorized();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->postJson($this->url, $this->corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->postJson($this->url, $this->corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    expect(DB::table('listing_leads')->count())->toBe(0);

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    $this->postJson($this->url, $this->corps)->assertCreated();
});

it('ignore organization_id, status, user_id, created_by et les dates imposés par le client', function (): void {
    $autre = C::organisation();
    $inconnu = (string) Str::uuid7();

    $id = $this->postJson($this->url, [...$this->corps, 'organization_id' => $autre->id, 'status' => 'answered', 'user_id' => $inconnu, 'created_by' => $inconnu, 'answered_at' => '2020-01-01 00:00:00', 'event_id' => $inconnu])
        ->assertCreated()->assertJsonPath('data.status', 'new')->json('data.id');

    $enBase = C::dans($this->org, fn (): ListingLead => ListingLead::query()->findOrFail($id));
    expect($enBase->organization_id)->toBe($this->org->id)
        ->and($enBase->status)->toBe(LeadStatus::New)
        ->and($enBase->user_id)->toBeNull()
        ->and($enBase->created_by)->toBe($this->moi->id)
        ->and($enBase->answered_at)->toBeNull()
        ->and($enBase->event_id)->toBeNull();
    expect(DB::table('listing_leads')->where('organization_id', $autre->id)->count())->toBe(0);
});

it('journalise la création sans nom, e-mail, téléphone, message ni créneau en clair', function (): void {
    $id = $this->postJson($this->url, $this->corps)->assertCreated()->json('data.id');

    $journal = json_encode(AuditLog::query()->where('subject_id', $id)->get()->toArray(), JSON_THROW_ON_ERROR);

    expect($journal)->toContain('created')
        ->not->toContain('Marie Dupont')->not->toContain('marie.dupont@example.com')->not->toContain('12 34 56 78')->not->toContain('Appel reçu')->not->toContain('Jeudi 14');
});

it('limite les créations par minute', function (): void {
    foreach (range(1, 30) as $n) {
        $this->postJson($this->url, $this->corps)->assertCreated();
    }

    $this->postJson($this->url, $this->corps)->assertStatus(429);
});

it('expose la source, l\'annonce enrichie et les coordonnées du prospect en liste et en détail', function (): void {
    $agence = demandeAgence($this);
    $marketplace = demandeMarketplace($this);

    $liste = collect($this->getJson(M::url($this->org, '/leads'))->assertOk()->json('data'))->keyBy('id');

    expect($liste[$agence->id]['source'])->toBe('walk_in')
        ->and($liste[$agence->id]['requester'])->toBe(['display_name' => 'Marie Dupont', 'email' => 'marie.dupont@example.com', 'phone' => '0612345678'])
        ->and($liste[$agence->id]['listing']['city'])->toBe('Lyon')
        ->and($liste[$agence->id]['listing']['price'])->toBe(['amount' => 85000, 'currency' => 'EUR'])
        ->and($liste[$marketplace->id]['source'])->toBe('app')
        ->and($liste[$marketplace->id]['requester'])->toBe(['display_name' => 'Awa K.', 'email' => null, 'phone' => null]);

    $this->getJson(M::url($this->org, "/leads/{$agence->id}"))->assertOk()
        ->assertJsonPath('data.source', 'walk_in')->assertJsonPath('data.requester.email', 'marie.dupont@example.com')->assertJsonPath('data.listing.status', 'published');
    $detail = $this->getJson(M::url($this->org, "/leads/{$marketplace->id}"))->assertOk();
    expect($detail->json('data.requester'))->toBe(['display_name' => 'Awa K.', 'email' => null, 'phone' => null])
        ->and($detail->getContent())->not->toContain('awa.koffi')->not->toContain('example.com');
});

it('expose une annonce sans prix ni ville avec des null', function (): void {
    $brouillon = M::annonce($this->org, ['city_id' => null, 'price_minor' => null], ListingStatus::Draft);
    $demande = demandeAgence($this, ['listing_id' => $brouillon->id]);

    $this->getJson(M::url($this->org, "/leads/{$demande->id}"))->assertOk()
        ->assertJsonPath('data.listing.city', null)->assertJsonPath('data.listing.price', null)->assertJsonPath('data.listing.status', 'draft');
});

it('charge ville et prix en lot, sans requête par demande', function (): void {
    foreach (range(1, 6) as $n) {
        demandeAgence($this);
        demandeMarketplace($this);
    }

    DB::enableQueryLog();
    $this->getJson(M::url($this->org, '/leads'))->assertOk();
    $requetes = collect(DB::getQueryLog())->pluck('query');
    DB::disableQueryLog();

    expect($requetes->filter(fn (string $q): bool => str_contains($q, 'from "listings"') || str_contains($q, 'from `listings`'))->count())->toBe(1)
        ->and($requetes->filter(fn (string $q): bool => str_contains($q, 'from "geo_cities"') || str_contains($q, 'from `geo_cities`'))->count())->toBe(1);
});

it('garde le filtre par statut', function (): void {
    $nouvelle = demandeAgence($this);
    $traitee = demandeAgence($this, ['status' => 'answered', 'answered_at' => '2026-12-01 11:00:00']);

    $ids = fn (string $statut): array => array_column($this->getJson(M::url($this->org, "/leads?status={$statut}"))->assertOk()->json('data'), 'id');

    expect($ids('new'))->toBe([$nouvelle->id])->and($ids('answered'))->toBe([$traitee->id]);
});

it('rouvre une demande traitée en conservant la visite planifiée, et reste rejouable', function (): void {
    $evenement = (string) Str::uuid7();
    $demande = demandeAgence($this, ['status' => 'answered', 'answered_at' => '2026-12-01 11:00:00', 'event_id' => $evenement]);
    $url = M::url($this->org, "/leads/{$demande->id}/reopen");

    $premier = $this->postJson($url)->assertOk()
        ->assertJsonPath('data.status', 'new')->assertJsonPath('data.answered_at', null)->assertJsonPath('data.event_id', $evenement)->json('data');

    $enBase = C::dans($this->org, fn (): ListingLead => ListingLead::query()->findOrFail($demande->id));
    expect($enBase->status)->toBe(LeadStatus::New)->and($enBase->answered_at)->toBeNull()->and($enBase->event_id)->toBe($evenement);

    expect($this->postJson($url)->assertOk()->json('data'))->toBe($premier);
    expect(array_column($this->getJson(M::url($this->org, '/leads?status=new'))->assertOk()->json('data'), 'id'))->toBe([$demande->id]);
});

it('rouvre aussi une demande du marketplace sans exposer de coordonnée', function (): void {
    $demande = demandeMarketplace($this, ['status' => 'answered', 'answered_at' => '2026-12-01 11:00:00']);

    $this->postJson(M::url($this->org, "/leads/{$demande->id}/reopen"))->assertOk()
        ->assertJsonPath('data.status', 'new')->assertJsonPath('data.source', 'app')->assertJsonPath('data.requester.email', null);
});

it('laisse inchangée une demande déjà nouvelle à la réouverture', function (): void {
    $demande = demandeAgence($this);

    $this->postJson(M::url($this->org, "/leads/{$demande->id}/reopen"))->assertOk()->assertJsonPath('data.status', 'new');
});

it('protège la réouverture : 401, 403, et 404 hors de l\'organisation', function (): void {
    $demande = demandeAgence($this, ['status' => 'answered', 'answered_at' => '2026-12-01 11:00:00']);
    $url = M::url($this->org, "/leads/{$demande->id}/reopen");
    $autre = C::organisation();
    $annonceEtrangere = M::annonce($autre);
    $etrangere = C::dans($autre, fn (): ListingLead => ListingLead::query()->forceCreate([
        'listing_id' => $annonceEtrangere->id, 'user_id' => null, 'prospect_name' => 'Autre', 'requested_slot' => 'Lundi', 'source' => 'other', 'status' => 'answered', 'answered_at' => '2026-12-01 11:00:00',
    ]));

    $this->postJson(M::url($this->org, "/leads/{$etrangere->id}/reopen"))->assertNotFound()->assertJsonPath('code', 'lead_not_found');
    $this->postJson(M::url($this->org, '/leads/pas-un-uuid/reopen'))->assertNotFound()->assertJsonPath('code', 'lead_not_found');
    $this->postJson(M::url($this->org, '/leads/'.Str::uuid7().'/reopen'))->assertNotFound()->assertJsonPath('code', 'lead_not_found');
    expect(C::dans($autre, fn (): LeadStatus => ListingLead::query()->findOrFail($etrangere->id)->status))->toBe(LeadStatus::Answered);

    auth()->forgetGuards();
    $this->postJson($url)->assertUnauthorized();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->postJson($url)->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->postJson($url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    expect(C::dans($this->org, fn (): LeadStatus => ListingLead::query()->findOrFail($demande->id)->status))->toBe(LeadStatus::Answered);
});

it('traite puis rouvre un lead créé par l\'agence', function (): void {
    $id = $this->postJson($this->url, $this->corps)->assertCreated()->json('data.id');

    $this->postJson(M::url($this->org, "/leads/{$id}/answer"))->assertOk()->assertJsonPath('data.status', 'answered');
    $this->postJson(M::url($this->org, "/leads/{$id}/reopen"))->assertOk()->assertJsonPath('data.status', 'new')->assertJsonPath('data.answered_at', null);
});
