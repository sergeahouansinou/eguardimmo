<?php

declare(strict_types=1);

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\PriceUnit;
use App\Modules\Listings\Models\AgencyReport;
use App\Modules\Listings\Models\ListingReview;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Models\OrganizationPublicProfile;
use Illuminate\Support\Carbon;
use Tests\Feature\Listings\AgencyContext as A;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Carbon::setTestNow('2026-12-22 09:00:00');
});

afterEach(fn () => Carbon::setTestNow());

it('liste les agences visibles avec leur forme exacte, sans donnée interne', function (): void {
    $lilas = A::agence('Agence des Lilas', profil: ['show_phone' => true, 'show_email' => false], identite: ['phone' => '+33 1 45 98 00 00', 'contact_email' => 'contact@lilas.example'], annonces: 2);
    $profil = A::profil($lilas);

    $reponse = $this->getJson('/api/v1/marketplace/agencies')->assertOk();

    expect($reponse->json())->toBe([
        'data' => [[
            'ref' => $profil->public_ref,
            'name' => 'Agence des Lilas',
            'address' => '12 rue des Lilas, Limeil-Brévannes',
            'listings_count' => 2,
            'has_phone' => true,
            'has_email' => false,
            'verified' => false,
        ]],
        'meta' => ['has_more' => false, 'next_cursor' => null],
    ]);

    $corps = $reponse->getContent();
    foreach ([$lilas->id, 'organization', 'suspended', 'siren', 'contact@lilas.example', '+33 1 45'] as $interdit) {
        expect($corps)->not->toContain($interdit);
    }
});

it('ne montre jamais une agence sans fiche publique activée, sans annonce publiée, suspendue ou individuelle', function (): void {
    $visible = A::agence('Agence visible');
    A::agence('Fiche désactivée', profil: ['listed' => false]);
    A::agence('Sans annonce publiée', annonces: 0);
    $brouillons = A::agence('Brouillons seulement', annonces: 0);
    M::annonce($brouillons, [], ListingStatus::Draft);
    M::annonce($brouillons, [], ListingStatus::Archived);
    $suspendue = A::agence('Agence suspendue');
    $suspendue->forceFill(['suspended_at' => now()])->save();
    $individuelle = A::agence('Bailleur individuel');
    $individuelle->forceFill(['kind' => OrganizationKind::Individual])->save();
    $sansIdentite = C::organisation();
    C::dans($sansIdentite, fn () => (new OrganizationPublicProfile)->forceFill(['public_ref' => 'abcdefghjkmn', 'listed' => true])->save());
    M::annonce($sansIdentite);
    C::organisation();

    $noms = $this->getJson('/api/v1/marketplace/agencies')->assertOk()->json('data.*.name');

    expect($noms)->toBe(['Agence visible']);
    $this->getJson('/api/v1/marketplace/agencies/abcdefghjkmn')->assertNotFound();
    $this->getJson('/api/v1/marketplace/agencies/'.A::profil($visible)->public_ref)->assertOk();
});

it('ne compte et ne montre que les annonces publiées', function (): void {
    $agence = A::agence('Agence mixte', annonces: 1);
    M::annonce($agence, [], ListingStatus::Draft);
    M::annonce($agence, [], ListingStatus::Archived);

    $this->getJson('/api/v1/marketplace/agencies')->assertOk()->assertJsonPath('data.0.listings_count', 1);
});

it('trie par nom, pagine par curseur et refuse un curseur invalide', function (): void {
    foreach (['Zénith Immobilier', 'Alpha Immo', 'émeraude Gestion', 'Beta Immo'] as $nom) {
        A::agence($nom);
    }

    $page1 = $this->getJson('/api/v1/marketplace/agencies?per_page=3')->assertOk();
    expect($page1->json('data.*.name'))->toBe(['Alpha Immo', 'Beta Immo', 'émeraude Gestion'])
        ->and($page1->json('meta.has_more'))->toBeTrue();

    $page2 = $this->getJson('/api/v1/marketplace/agencies?per_page=3&after='.$page1->json('meta.next_cursor'))->assertOk();
    expect($page2->json('data.*.name'))->toBe(['Zénith Immobilier'])
        ->and($page2->json('meta'))->toBe(['has_more' => false, 'next_cursor' => null]);

    foreach (['pas%20un%20curseur', 'AAAA', str_repeat('a', 500), base64_encode('sans-barre')] as $mauvais) {
        $this->getJson('/api/v1/marketplace/agencies?after='.$mauvais)->assertUnprocessable()->assertJsonValidationErrors('after');
    }
});

it('filtre par nom (sans accents ni casse) et par zone', function (): void {
    A::agence('Cabinet Éclair');
    A::agence('Immo Paris', ['postal_code' => '75011', 'city' => 'Paris']);
    A::agence('Immo Lyon', ['postal_code' => '69003', 'city' => 'Lyon']);
    A::agence('Immo Bruxelles', ['postal_code' => '1000', 'city' => 'Bruxelles', 'country' => 'BE']);

    $noms = fn (string $requete): array => $this->getJson('/api/v1/marketplace/agencies?'.$requete)->assertOk()->json('data.*.name');

    expect($noms('q=eclair'))->toBe(['Cabinet Éclair'])
        ->and($noms('q=IMMO'))->toBe(['Immo Bruxelles', 'Immo Lyon', 'Immo Paris'])
        ->and($noms('zone=paris'))->toBe(['Immo Paris'])
        ->and($noms('zone=rhone'))->toBe(['Immo Lyon'])
        ->and($noms('zone=val-de-marne'))->toBe(['Cabinet Éclair'])
        ->and($noms('zone=inconnue'))->toBe([])
        ->and($noms('q=introuvable'))->toBe([]);
});

it('refuse les paramètres de liste invalides', function (string $requete, string $champ): void {
    $this->getJson("/api/v1/marketplace/agencies?{$requete}")->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'terme trop court' => ['q=a', 'q'],
    'terme trop long' => ['q='.'xx'.'xxxxxxxxxx'.'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', 'q'],
    'balise' => ['q=%3Cscript%3E', 'q'],
    'caractère de contrôle' => ['q=ab%00cd', 'q'],
    'tableau' => ['q[]=abc', 'q'],
    'zone tableau' => ['zone[]=paris', 'zone'],
    'zone avec majuscule' => ['zone=Paris', 'zone'],
    'zone avec balise' => ['zone=%3Cb%3E', 'zone'],
    'per_page trop grand' => ['per_page=25', 'per_page'],
    'per_page nul' => ['per_page=0', 'per_page'],
    'per_page tableau' => ['per_page[]=2', 'per_page'],
]);

it('liste les zones des agences visibles par nombre décroissant', function (): void {
    A::agence('Paris A', ['postal_code' => '75011', 'city' => 'Paris']);
    A::agence('Paris B', ['postal_code' => '75012', 'city' => 'Paris']);
    A::agence('Lyon A', ['postal_code' => '69003', 'city' => 'Lyon']);
    A::agence('Corse A', ['postal_code' => '20000', 'city' => 'Ajaccio']);
    A::agence('Belge', ['postal_code' => '1000', 'city' => 'Bruxelles', 'country' => 'BE']);
    A::agence('Fiche désactivée', ['postal_code' => '33000', 'city' => 'Bordeaux'], profil: ['listed' => false]);

    $this->getJson('/api/v1/marketplace/agency-zones')->assertOk()->assertExactJson(['data' => [
        ['slug' => 'paris', 'name' => 'Paris', 'count' => 2],
        ['slug' => 'corse-du-sud', 'name' => 'Corse-du-Sud', 'count' => 1],
        ['slug' => 'rhone', 'name' => 'Rhône', 'count' => 1],
    ]]);
});

it('vide la liste des zones quand aucune agence n\'est visible', function (): void {
    $this->getJson('/api/v1/marketplace/agency-zones')->assertOk()->assertExactJson(['data' => []]);
    $this->getJson('/api/v1/marketplace/agencies')->assertOk()->assertExactJson(['data' => [], 'meta' => ['has_more' => false, 'next_cursor' => null]]);
});

it('sert la fiche d\'une agence avec sa forme exacte, téléphone et e-mail publics seulement si l\'agence l\'a choisi', function (): void {
    $agence = A::agence('Agence des Lilas', profil: ['show_phone' => true, 'show_email' => true, 'verified_at' => now()], identite: ['phone' => '+33 1 45 98 00 00', 'contact_email' => 'contact@lilas.example'], annonces: 0);
    M::annonce($agence, ['kind' => ListingKind::ShortStay]);
    M::annonce($agence, ['kind' => ListingKind::ShortStay]);
    M::annonce($agence, ['kind' => ListingKind::LongTerm, 'price_unit' => PriceUnit::Month]);
    M::annonce($agence, [], ListingStatus::Draft);
    $ref = A::profil($agence)->public_ref;

    $reponse = $this->getJson("/api/v1/marketplace/agencies/{$ref}")->assertOk();

    expect($reponse->json())->toBe(['data' => [
        'ref' => $ref,
        'name' => 'Agence des Lilas',
        'legal_name' => 'SAS Immobilière des Lilas',
        'siren' => '552100554',
        'professional_card' => 'CPI 9401 2016 000 012 345',
        'address' => '12 rue des Lilas, Limeil-Brévannes',
        'postal_code' => '94450',
        'city' => 'Limeil-Brévannes',
        'verified' => true,
        'member_since' => '2026-12-22',
        'phone' => '+33 1 45 98 00 00',
        'email' => 'contact@lilas.example',
        'listings_count' => 3,
        'short_term_count' => 2,
        'long_term_count' => 1,
        'rating' => null,
    ]]);
    expect($reponse->getContent())->not->toContain($agence->id)->not->toContain('organization');
});

it('masque téléphone et e-mail quand l\'agence ne les a pas rendus publics', function (): void {
    $agence = A::agence('Agence discrète', identite: ['phone' => '+33 1 45 98 00 00', 'contact_email' => 'secret@discrete.example']);
    $ref = A::profil($agence)->public_ref;

    $reponse = $this->getJson("/api/v1/marketplace/agencies/{$ref}")->assertOk();

    expect($reponse->json('data.phone'))->toBeNull()->and($reponse->json('data.email'))->toBeNull()
        ->and($reponse->getContent())->not->toContain('secret@discrete.example')->not->toContain('45 98 00 00');
    $this->getJson('/api/v1/marketplace/agencies')->assertOk()->assertJsonPath('data.0.has_phone', false)->assertJsonPath('data.0.has_email', false);
});

it('indique has_phone faux quand le téléphone est public mais non renseigné', function (): void {
    A::agence('Sans numéro', profil: ['show_phone' => true, 'show_email' => true]);

    $this->getJson('/api/v1/marketplace/agencies')->assertOk()->assertJsonPath('data.0.has_phone', false)->assertJsonPath('data.0.has_email', false);
});

it('calcule la note de l\'agence sur les avis publiés de ses annonces publiées seulement', function (): void {
    $agence = A::agence('Agence notée', annonces: 0);
    $a = M::annonce($agence);
    $b = M::annonce($agence);
    $brouillon = M::annonce($agence, [], ListingStatus::Draft);
    $autre = A::agence('Autre agence');
    $ref = A::profil($agence)->public_ref;

    foreach ([[$a, 5], [$a, 4], [$b, 4]] as [$annonce, $note]) {
        ListingReview::factory()->create(['listing_id' => $annonce->id, 'user_id' => User::factory()->create()->id, 'rating' => $note]);
    }
    ListingReview::factory()->pending()->create(['listing_id' => $a->id, 'user_id' => User::factory()->create()->id, 'rating' => 1]);
    ListingReview::factory()->create(['listing_id' => $brouillon->id, 'user_id' => User::factory()->create()->id, 'rating' => 1]);
    ListingReview::factory()->create(['listing_id' => M::annonce($autre)->id, 'user_id' => User::factory()->create()->id, 'rating' => 1]);

    $this->getJson("/api/v1/marketplace/agencies/{$ref}")->assertOk()->assertJsonPath('data.rating', ['average' => 4.3, 'count' => 3]);
});

it('répond 404 identique pour une agence inconnue, mal formée, désactivée ou sans annonce publiée', function (): void {
    $desactivee = A::agence('Désactivée', profil: ['listed' => false]);
    $vide = A::agence('Vide', annonces: 0);
    $suspendue = A::agence('Suspendue');
    $suspendue->forceFill(['suspended_at' => now()])->save();

    $refs = ['aaaaaaaaaaaa', 'pas-une-ref', 'ABCDEFGHJKMN', A::profil($desactivee)->public_ref, A::profil($vide)->public_ref, A::profil($suspendue)->public_ref, $desactivee->id];

    foreach ($refs as $ref) {
        foreach (['', '/listings', '/reviews'] as $suite) {
            $this->getJson("/api/v1/marketplace/agencies/{$ref}{$suite}")->assertNotFound();
        }
    }
    $this->getJson('/api/v1/marketplace/agencies/'.A::profil($vide)->public_ref)->assertNotFound()->assertJsonPath('code', 'agency_not_found');
    $this->getJson('/api/v1/marketplace/agencies/'.A::profil($desactivee)->public_ref)->assertNotFound()->assertJsonPath('code', 'agency_not_found');
});

it('liste les annonces publiées de l\'agence, avec filtre de genre, sans celles d\'une autre agence', function (): void {
    $agence = A::agence('Agence des Lilas', annonces: 0);
    $court = M::annonce($agence, ['title' => 'Court séjour']);
    $long = M::annonce($agence, ['title' => 'Long terme', 'kind' => ListingKind::LongTerm, 'price_unit' => PriceUnit::Month]);
    M::annonce($agence, ['title' => 'Brouillon'], ListingStatus::Draft);
    M::annonce($agence, ['title' => 'Archivée'], ListingStatus::Archived);
    A::agence('Autre', annonces: 1);
    $ref = A::profil($agence)->public_ref;

    $tous = $this->getJson("/api/v1/marketplace/agencies/{$ref}/listings")->assertOk();
    expect($tous->json('data.*.title'))->toEqualCanonicalizing(['Court séjour', 'Long terme'])
        ->and($tous->json('meta'))->toBe(['has_more' => false, 'next_cursor' => null])
        ->and($tous->json('data.0.host.agency_ref'))->toBe($ref)
        ->and(array_keys($tous->json('data.0')))->toContain('location', 'cover_url');

    expect($this->getJson("/api/v1/marketplace/agencies/{$ref}/listings?kind=long_term")->assertOk()->json('data.*.ref'))->toBe([$long->public_ref])
        ->and($this->getJson("/api/v1/marketplace/agencies/{$ref}/listings?kind=short_stay")->assertOk()->json('data.*.ref'))->toBe([$court->public_ref]);
});

it('pagine les annonces de l\'agence par curseur', function (): void {
    $agence = A::agence('Agence des Lilas', annonces: 0);
    foreach (range(1, 3) as $i) {
        M::annonce($agence, ['published_at' => now()->subMinutes($i)]);
    }
    $ref = A::profil($agence)->public_ref;

    $page1 = $this->getJson("/api/v1/marketplace/agencies/{$ref}/listings?per_page=2")->assertOk();
    $page2 = $this->getJson("/api/v1/marketplace/agencies/{$ref}/listings?per_page=2&after=".$page1->json('meta.next_cursor'))->assertOk();

    expect($page1->json('data'))->toHaveCount(2)->and($page1->json('meta.has_more'))->toBeTrue()
        ->and($page2->json('data'))->toHaveCount(1)->and($page2->json('meta.has_more'))->toBeFalse()
        ->and(array_merge($page1->json('data.*.ref'), $page2->json('data.*.ref')))->toHaveCount(3)->and(array_unique(array_merge($page1->json('data.*.ref'), $page2->json('data.*.ref'))))->toHaveCount(3);
});

it('refuse les paramètres invalides des annonces de l\'agence', function (string $requete, string $champ): void {
    $ref = A::profil(A::agence('Agence des Lilas'))->public_ref;

    $this->getJson("/api/v1/marketplace/agencies/{$ref}/listings?{$requete}")->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'genre inconnu' => ['kind=villa', 'kind'],
    'genre tableau' => ['kind[]=short_stay', 'kind'],
    'per_page trop grand' => ['per_page=100', 'per_page'],
    'curseur invalide' => ['after=nimportequoi', 'after'],
]);

it('agrège les avis des annonces publiées de l\'agence, avec le résumé', function (): void {
    $agence = A::agence('Agence notée', annonces: 0);
    $a = M::annonce($agence);
    $b = M::annonce($agence);
    $brouillon = M::annonce($agence, [], ListingStatus::Draft);
    $ref = A::profil($agence)->public_ref;
    $avis = [];

    foreach ([[$a, 5, '2026-12-01 10:00:00'], [$b, 4, '2026-12-02 10:00:00'], [$a, 2, '2026-12-03 10:00:00']] as [$annonce, $note, $date]) {
        $avis[] = ListingReview::factory()->create(['listing_id' => $annonce->id, 'user_id' => User::factory()->create(['name' => 'Marie Lambert'])->id, 'rating' => $note, 'created_at' => Carbon::parse($date)]);
    }
    ListingReview::factory()->pending()->create(['listing_id' => $a->id, 'user_id' => User::factory()->create()->id, 'rating' => 1]);
    ListingReview::factory()->create(['listing_id' => $brouillon->id, 'user_id' => User::factory()->create()->id, 'rating' => 1]);
    ListingReview::factory()->create(['listing_id' => M::annonce(A::agence('Autre'))->id, 'user_id' => User::factory()->create()->id, 'rating' => 1]);

    $reponse = $this->getJson("/api/v1/marketplace/agencies/{$ref}/reviews")->assertOk();

    expect($reponse->json('data.*.rating'))->toBe([2, 4, 5])
        ->and($reponse->json('data.0'))->toBe([
            'id' => $avis[2]->id,
            'author_name' => 'Marie L.',
            'rating' => 2,
            'comment' => 'Séjour très agréable.',
            'verified_stay' => false,
            'created_at' => $avis[2]->created_at->toIso8601String(),
        ])
        ->and($reponse->json('meta'))->toEqual(['next_cursor' => null, 'summary' => ['average' => 3.7, 'count' => 3, 'distribution' => [5 => 1, 4 => 1, 3 => 0, 2 => 1, 1 => 0]]]);

    expect($this->getJson("/api/v1/marketplace/agencies/{$ref}/reviews?rating=5")->assertOk()->json('data.*.rating'))->toBe([5])
        ->and($this->getJson("/api/v1/marketplace/agencies/{$ref}/reviews?sort=top&per_page=1")->assertOk()->json('data.0.rating'))->toBe(5)
        ->and($this->getJson("/api/v1/marketplace/agencies/{$ref}/reviews?per_page=2")->assertOk()->json('meta.next_cursor'))->not->toBeNull();
});

it('rend une liste d\'avis vide avec un résumé nul pour une agence sans avis', function (): void {
    $ref = A::profil(A::agence('Sans avis'))->public_ref;

    $this->getJson("/api/v1/marketplace/agencies/{$ref}/reviews")->assertOk()->assertJsonPath('data', [])->assertJsonPath('meta.summary.average', null)->assertJsonPath('meta.summary.count', 0);
});

it('refuse les paramètres invalides des avis de l\'agence', function (string $requete): void {
    $ref = A::profil(A::agence('Agence'))->public_ref;

    $this->getJson("/api/v1/marketplace/agencies/{$ref}/reviews?{$requete}")->assertUnprocessable();
})->with(['rating=2', 'sort[]=top', 'per_page=51', 'cursor=xx', 'rating[]=5']);

it('enregistre un signalement d\'agence et renvoie un accusé sans détail ni identifiant', function (): void {
    $agence = A::agence('Agence signalée');
    $ref = A::profil($agence)->public_ref;
    $moi = M::voyageur();
    $this->actingAs($moi);

    $reponse = $this->postJson("/api/v1/marketplace/agencies/{$ref}/reports", ['target' => 'agency', 'reason' => 'scam', 'details' => '  Frais cachés.  '])->assertCreated();

    $enBase = AgencyReport::query()->firstOrFail();
    expect($reponse->json())->toBe(['data' => [
        'id' => $enBase->id,
        'target' => 'agency',
        'reason' => 'scam',
        'created_at' => '2026-12-22T09:00:00+00:00',
    ]])
        ->and($enBase->agency_organization_id)->toBe($agence->id)->and($enBase->user_id)->toBe($moi->id)
        ->and($enBase->details)->toBe('Frais cachés.')->and($enBase->status->value)->toBe('open');
    expect($reponse->getContent())->not->toContain($agence->id)->not->toContain('Frais');
});

it('accepte un signalement sans target et sans détail, sauf pour « other »', function (): void {
    $ref = A::profil(A::agence('Agence signalée'))->public_ref;
    $this->actingAs(M::voyageur());

    $this->postJson("/api/v1/marketplace/agencies/{$ref}/reports", ['reason' => 'misleading'])->assertCreated()->assertJsonPath('data.target', 'agency');
    $this->actingAs(M::voyageur())->postJson("/api/v1/marketplace/agencies/{$ref}/reports", ['reason' => 'other'])->assertUnprocessable()->assertJsonValidationErrors('details');
    $this->actingAs(M::voyageur())->postJson("/api/v1/marketplace/agencies/{$ref}/reports", ['reason' => 'other', 'details' => 'Injoignable.'])->assertCreated();
    expect(AgencyReport::query()->count())->toBe(2);
});

it('exige un compte vérifié et refuse le jeton opérateur pour signaler une agence', function (): void {
    $ref = A::profil(A::agence('Agence signalée'))->public_ref;
    $url = "/api/v1/marketplace/agencies/{$ref}/reports";
    $this->postJson($url, ['reason' => 'scam'])->assertUnauthorized();

    $this->actingAs(User::factory()->unverified()->create());
    $this->postJson($url, ['reason' => 'scam'])->assertForbidden()->assertJsonPath('code', 'email_unverified');

    $moi = M::voyageur();
    $operateur = $moi->createToken('console', ['operator'])->plainTextToken;
    app('auth')->forgetGuards();
    $this->withToken($operateur)->postJson($url, ['reason' => 'scam'])->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    expect(AgencyReport::query()->count())->toBe(0);
});

it('refuse un second signalement du même compte, mais en accepte d\'un autre compte', function (): void {
    $ref = A::profil(A::agence('Agence signalée'))->public_ref;
    $url = "/api/v1/marketplace/agencies/{$ref}/reports";
    $this->actingAs(M::voyageur());

    $this->postJson($url, ['reason' => 'scam'])->assertCreated();
    $this->postJson($url, ['reason' => 'spam'])->assertStatus(422);
    $this->postJson($url, ['reason' => 'misleading'])->assertConflict()->assertJsonPath('code', 'report_already_submitted');
    $this->actingAs(M::voyageur())->postJson($url, ['reason' => 'misleading'])->assertCreated();
    expect(AgencyReport::query()->count())->toBe(2);
});

it('refuse à un membre de l\'agence de la signaler', function (): void {
    $agence = A::agence('Agence signalée');
    $ref = A::profil($agence)->public_ref;
    $this->actingAs(C::membre($agence, MemberRole::Manager));

    $this->postJson("/api/v1/marketplace/agencies/{$ref}/reports", ['reason' => 'scam'])->assertForbidden()->assertJsonPath('code', 'report_forbidden');
    expect(AgencyReport::query()->count())->toBe(0);
});

it('répond 404 au signalement d\'une agence invisible et ne crée rien', function (): void {
    $desactivee = A::agence('Désactivée', profil: ['listed' => false]);
    $vide = A::agence('Vide', annonces: 0);
    $this->actingAs(M::voyageur());

    foreach (['aaaaaaaaaaaa', 'pas-une-ref', A::profil($desactivee)->public_ref, A::profil($vide)->public_ref, $desactivee->id] as $ref) {
        $this->postJson("/api/v1/marketplace/agencies/{$ref}/reports", ['reason' => 'scam'])->assertNotFound();
    }
    expect(AgencyReport::query()->count())->toBe(0);
});

it('refuse un corps de signalement hors liste blanche', function (array $corps, string $champ): void {
    $ref = A::profil(A::agence('Agence signalée'))->public_ref;
    $this->actingAs(M::voyageur());

    $this->postJson("/api/v1/marketplace/agencies/{$ref}/reports", $corps)->assertUnprocessable()->assertJsonValidationErrors($champ);
    expect(AgencyReport::query()->count())->toBe(0);
})->with([
    'motif absent' => [[], 'reason'],
    'motif inconnu' => [['reason' => 'haine'], 'reason'],
    'motif tableau' => [['reason' => ['scam']], 'reason'],
    'cible annonce' => [['target' => 'listing', 'reason' => 'scam'], 'target'],
    'détails avec balise' => [['reason' => 'scam', 'details' => '<b>x</b>'], 'details'],
    'détails avec caractère de contrôle' => [['reason' => 'scam', 'details' => "a\u{0000}b"], 'details'],
    'détails trop longs' => [['reason' => 'scam', 'details' => str_repeat('a', 1001)], 'details'],
    'détails tableau' => [['reason' => 'scam', 'details' => ['x']], 'details'],
]);

it('efface les détails d\'un signalement d\'agence à la suppression du compte, sans toucher au motif', function (): void {
    $ref = A::profil(A::agence('Agence signalée'))->public_ref;
    $moi = M::voyageur();
    $this->actingAs($moi)->postJson("/api/v1/marketplace/agencies/{$ref}/reports", ['reason' => 'other', 'details' => 'Texte personnel.'])->assertCreated();

    event(new AccountDeleted($moi->id));

    $enBase = AgencyReport::query()->firstOrFail();
    expect($enBase->details)->toBeNull()->and($enBase->reason->value)->toBe('other');
});

it('applique un limiteur nommé aux lectures publiques d\'agences', function (): void {
    for ($i = 1; $i <= 60; $i++) {
        expect($this->getJson('/api/v1/marketplace/agency-zones')->status())->toBe(200);
    }

    $this->getJson('/api/v1/marketplace/agency-zones')->assertTooManyRequests();
    $this->getJson('/api/v1/marketplace/agencies')->assertTooManyRequests();
});

it('expose agency_ref sur la carte d\'une annonce de l\'agence listée, null sinon', function (): void {
    $agence = A::agence('Agence des Lilas', annonces: 0);
    $annonce = M::annonce($agence);
    $desactivee = A::agence('Désactivée', profil: ['listed' => false], annonces: 0);
    $autre = M::annonce($desactivee);

    $this->getJson("/api/v1/marketplace/listings/{$annonce->public_ref}")->assertOk()->assertJsonPath('data.host', ['name' => 'Agence des Lilas', 'agency_ref' => A::profil($agence)->public_ref]);
    $this->getJson("/api/v1/marketplace/listings/{$autre->public_ref}")->assertOk()->assertJsonPath('data.host', ['name' => 'Désactivée', 'agency_ref' => null]);
});
