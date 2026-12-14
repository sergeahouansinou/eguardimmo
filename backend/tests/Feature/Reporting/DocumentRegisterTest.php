<?php

declare(strict_types=1);

use App\Modules\Documents\Models\LibraryDocument;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Parties\Models\Party;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Documents\DocumentsContext as D;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Mandates\MandatesSecurityContext as X;
use Tests\Feature\Properties\PropertiesContext as P;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;

beforeEach(function (): void {
    C::preparer($this);
    config(['documents.malware.scanner' => 'fake', 'documents.malware.fake_unavailable' => false]);
    $this->org = C::organisation();
    ['bail' => $this->bail, 'lot' => $this->lot, 'locataire' => $this->locataire] = C::bail($this->org);
    L::dans($this->org, fn () => Party::query()->whereKey($this->locataire->id)->update(['display_name' => 'Chloé Durand']));
    $this->actingAs(L::titulaire($this->org));

    $deposer = fn (string $nom, array $corps = []): array => $this->post(D::url($this->org, '/library'), ['file' => D::pdf($nom), 'kind' => 'other', ...$corps], ['Accept' => 'application/json'])
        ->assertCreated()->json('data');
    $this->devis = $deposer('Devis plomberie.pdf', ['kind' => 'quote', 'subject_type' => 'unit', 'subject_id' => $this->lot->id, 'description' => 'Fuite sous l\'évier.']);
    $this->travelTo('2026-11-17 09:00:00');
    $this->courrier = $deposer('Courrier.pdf', ['kind' => 'lease', 'subject_type' => 'lease', 'subject_id' => $this->bail->id]);
    $this->travelTo('2026-11-18 09:00:00');
    $this->interne = $deposer('Zonage.pdf', ['kind' => 'compliance']);
    $this->ancienne = $deposer('Ancien.pdf');
    $this->postJson(D::url($this->org, "/library/{$this->ancienne['id']}/archive"), ['lock_version' => 1])->assertOk();

    $this->postJson("/api/v1/org/{$this->org->id}/leases/{$this->bail->id}/documents", ['stored_file_id' => $this->courrier['file']['id'], 'kind' => 'letter'])->assertCreated();
});

function registreDocuments(object $test, string $requete = ''): array
{
    return $test->getJson(R::url($test->org, "/documents{$requete}"))->assertOk()->json();
}

function nomsDe(array $reponse): array
{
    return array_map(fn (array $ligne): string => $ligne['file']['name'], $reponse['data']);
}

it('accepte les nouvelles catégories et la description, sans la journaliser en clair', function (): void {
    expect($this->devis['kind'])->toBe('quote')->and($this->devis['description'])->toBe('Fuite sous l\'évier.')->and($this->interne['kind'])->toBe('compliance')
        ->and(L::dans($this->org, fn () => LibraryDocument::query()->findOrFail($this->devis['id'])->description))->toBe('Fuite sous l\'évier.')
        ->and((string) json_encode(DB::table('audit_logs')->pluck('metadata')))->not->toContain('Fuite');

    $this->post(D::url($this->org, '/library'), ['file' => D::pdf(), 'kind' => 'report', 'description' => str_repeat('a', 1001)], ['Accept' => 'application/json'])
        ->assertUnprocessable();
});

it('liste les pièces avec leur rattachement, leur partage et les compteurs d\'onglets, sans chemin ni URL', function (): void {
    $reponse = registreDocuments($this);
    [$interne, $courrier, $devis] = $reponse['data'];

    expect(nomsDe($reponse))->toBe(['Zonage.pdf', 'Courrier.pdf', 'Devis plomberie.pdf'])
        ->and($reponse['counts'])->toBe(['active' => 3, 'archived' => 1])
        ->and($reponse['meta'])->toMatchArray(['total' => 3, 'last_page' => 1])
        ->and($devis['subject'])->toMatchArray(['type' => 'unit', 'id' => $this->lot->id])
        ->and($devis['subject']['label'])->toContain($this->lot->reference)
        ->and($courrier['subject']['label'])->toContain('Chloé Durand')
        ->and($interne['subject'])->toBeNull()
        ->and($courrier['sharing'])->toBe(['mandant' => false, 'tenant' => true])
        ->and($interne['sharing'])->toBe(['mandant' => false, 'tenant' => false])
        ->and(array_keys($devis['file']))->toBe(['id', 'name', 'mime_type', 'size_bytes', 'scan_status'])
        ->and((string) json_encode($reponse))->not->toContain('http')->not->toContain('path')
        ->and(array_column($reponse['facets']['subjects'], 'type'))->toEqualCanonicalizing(['lease', 'unit'])
        ->and(nomsDe(registreDocuments($this, '?view=archived')))->toBe(['Ancien.pdf'])
        ->and(Storage::disk('documents')->allFiles())->not->toBeEmpty();
});

it('filtre, trie, cherche et pagine', function (): void {
    expect(nomsDe(registreDocuments($this, '?kind=quote')))->toBe(['Devis plomberie.pdf'])
        ->and(nomsDe(registreDocuments($this, "?subject_type=lease&subject_id={$this->bail->id}")))->toBe(['Courrier.pdf'])
        ->and(nomsDe(registreDocuments($this, '?sharing=tenant')))->toBe(['Courrier.pdf'])
        ->and(nomsDe(registreDocuments($this, '?sharing=mandant')))->toBe([])
        ->and(nomsDe(registreDocuments($this, '?sharing=internal')))->toBe(['Zonage.pdf', 'Devis plomberie.pdf'])
        ->and(nomsDe(registreDocuments($this, '?filed_from=2026-11-17&filed_to=2026-11-17')))->toBe(['Courrier.pdf'])
        ->and(nomsDe(registreDocuments($this, '?sort=name')))->toBe(['Courrier.pdf', 'Devis plomberie.pdf', 'Zonage.pdf'])
        ->and(nomsDe(registreDocuments($this, '?q=plomb')))->toBe(['Devis plomberie.pdf'])
        ->and(nomsDe(registreDocuments($this, '?q=durand')))->toBe(['Courrier.pdf'])
        ->and(nomsDe(registreDocuments($this, '?q=durand&search_in=name')))->toBe([])
        ->and(nomsDe(registreDocuments($this, '?q='.urlencode($this->lot->reference).'&search_in=subject')))->toBe(['Devis plomberie.pdf']);

    $page = registreDocuments($this, '?per_page=2&page=2');
    expect(nomsDe($page))->toBe(['Devis plomberie.pdf'])->and($page['meta'])->toMatchArray(['total' => 3, 'last_page' => 2]);
});

it('signale le partage au mandant d\'une pièce du mandat', function (): void {
    $mandant = L::dans($this->org, fn () => M::partie($this->org));
    $mandat = M::actif($this->org, $this->lot, $mandant, ['ends_on' => '2027-12-31']);
    $piece = $this->post(D::url($this->org, '/library'), ['file' => D::pdf('Mandat.pdf'), 'kind' => 'mandate', 'subject_type' => 'mandate', 'subject_id' => $mandat->id], ['Accept' => 'application/json'])
        ->assertCreated()->json('data');
    $this->postJson("/api/v1/org/{$this->org->id}/mandates/{$mandat->id}/documents", ['stored_file_id' => $piece['file']['id'], 'kind' => 'mandate'])->assertCreated();

    $reponse = registreDocuments($this, '?sharing=mandant');

    expect(nomsDe($reponse))->toBe(['Mandat.pdf'])
        ->and($reponse['data'][0]['sharing'])->toBe(['mandant' => true, 'tenant' => false])
        ->and($reponse['data'][0]['subject']['label'])->toContain($mandat->reference);
});

it('masque les partages au comptable et lui refuse le filtre', function (): void {
    P::changerDeCompte($this, L::membre($this->org, MemberRole::Accountant));

    expect(array_column(registreDocuments($this)['data'], 'sharing'))->toBe([null, null, null]);
    $this->getJson(R::url($this->org, '/documents?sharing=tenant'))->assertForbidden()->assertJsonPath('code', 'role_forbidden');
});

it('exige un jeton, la bonne organisation et des paramètres en liste blanche', function (): void {
    $autre = C::organisation(nom: 'Autre agence');

    foreach (['?view=autre', '?kind=secret', '?subject_type=unit', '?sort=path', '?sharing=public', '?per_page=101'] as $requete) {
        $this->getJson(R::url($this->org, "/documents{$requete}"))->assertUnprocessable();
    }

    auth()->forgetGuards();
    $this->getJson(R::url($this->org, '/documents'))->assertUnauthorized();

    P::changerDeCompte($this, L::titulaire($autre));
    $this->getJson(R::url($this->org, '/documents'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    $vide = $this->getJson(R::url($autre, "/documents?subject_type=unit&subject_id={$this->lot->id}&q=durand"))->assertOk()->json();
    expect($vide['data'])->toBe([])->and($vide['facets']['subjects'])->toBe([]);

    $membre = L::membre($this->org, MemberRole::Owner);
    X::changer();
    $this->withToken(X::jetonOperateur($membre))->getJson(R::url($this->org, '/documents'))
        ->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
});
