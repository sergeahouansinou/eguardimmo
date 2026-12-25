<?php

declare(strict_types=1);

use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Identity\Http\Middleware\EnsureRecentReauthentication;
use App\Modules\Identity\Models\User;
use App\Modules\Leases\Actions\ExpireSignatureRequests;
use App\Modules\Leases\Actions\SignLeaseAsTenant;
use App\Modules\Leases\Data\ProofContext;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\SignatureKind;
use App\Modules\Leases\Events\LeaseSignatureRefused;
use App\Modules\Leases\Events\LeaseSignatureRequested;
use App\Modules\Leases\Events\LeaseSignatureSigned;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Parties\Models\Party;
use App\Shared\Http\ApiProblem;
use Carbon\CarbonImmutable;
use Illuminate\Database\QueryException;
use Illuminate\Http\Client\Factory;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeaseSignContext as S;
use Tests\Feature\Leases\LeasesReadContext as R;
use Tests\Feature\Tenant\TenantContext as T;
use Tests\Feature\Tenant\TenantWriteContext as W;

const PDF_BAIL = "%PDF-1.4\n1 0 obj << /Type /Page >> endobj\n2 0 obj << /Type /Page >> endobj\n3 0 obj << /Type /Pages >> endobj\n%%EOF\n";

beforeEach(function (): void {
    config(['sanctum.stateful' => ['locataire.eguardimmo.test'], 'leases.gotenberg.url' => 'http://gotenberg.test', 'leases.gotenberg.timeout' => 5]);
    Http::fake(['gotenberg.test/*' => Http::response(PDF_BAIL, 200)]);
    $this->w = W::monde($this);
    $this->org = $this->w['org'];
    $this->moi = User::factory()->create();
    $brouillon = S::brouillon($this->org);
    $this->bail = $brouillon['bail'];
    $this->partie = $brouillon['locataire'];
    L::dans($this->org, fn () => Party::query()->whereKey($this->partie->id)->update(['user_id' => $this->moi->id, 'display_name' => 'Awa Diallo']));
    $this->equipe = fn (string $chemin, string $methode = 'getJson', array $corps = [], $compte = null) => R::changerDeCompte($this, $compte ?? $this->w['manager'])
        ->{$methode}("/api/v1/org/{$this->org->id}{$chemin}", ...($methode === 'getJson' || $methode === 'deleteJson' ? [] : [$corps]));
    $this->envoyer = fn (?string $bail = null, ?string $partie = null, $compte = null) => ($this->equipe)('/leases/'.($bail ?? $this->bail->id).'/signature-requests', 'postJson', ['party_id' => $partie ?? $this->partie->id], $compte);
    $this->lire = fn (string $chemin = '', $compte = null) => T::comme($this, $compte ?? $this->moi)->getJson('/api/v1/tenant/lease-signatures'.$chemin);
    $this->ecrire = function (string $id, string $acte, array $corps, $compte = null, bool $reauth = true) {
        Cache::flush();
        T::comme($this, $compte ?? $this->moi);
        $this->flushSession();

        return $this->withSession($reauth ? [EnsureRecentReauthentication::CLE_MOT_DE_PASSE => now()->getTimestamp()] : [])
            ->postJson("/api/v1/tenant/lease-signatures/{$id}/{$acte}", $corps, ['Origin' => 'https://locataire.eguardimmo.test', 'Referer' => 'https://locataire.eguardimmo.test/']);
    };
    $this->signer = function (string $id, ?string $empreinte = null, $compte = null, bool $reauth = true, bool $lire = true) {
        $lire && ($this->lire)("/{$id}/document", $compte);

        return ($this->ecrire)($id, 'signature', [
            'agree' => true, 'signature_kind' => 'typed_name', 'document_sha256' => $empreinte ?? hash('sha256', PDF_BAIL),
        ], $compte, $reauth);
    };
    $this->ouvrir = fn (): string => ($this->envoyer)()->assertCreated()->json('data.id');
});

it('mène le parcours complet : envoi, lecture, document figé, signature, journal de preuve, bail toujours brouillon', function (): void {
    Event::fake([LeaseSignatureRequested::class, LeaseSignatureSigned::class]);
    $cree = ($this->envoyer)()->assertCreated();
    $id = $cree->json('data.id');

    expect($cree->json('data'))->toMatchArray(['status' => 'pending', 'party_id' => $this->partie->id, 'lease_changed_since_sent' => false])
        ->and($cree->json('data.document'))->toMatchArray(['sha256' => hash('sha256', PDF_BAIL), 'size_bytes' => strlen(PDF_BAIL), 'pages' => 2]);
    Event::assertDispatched(LeaseSignatureRequested::class, fn ($e): bool => $e->requestId === $id && $e->leaseId === $this->bail->id);

    $liste = ($this->lire)()->assertOk();
    expect($liste->json('data'))->toHaveCount(1)->and($liste->json('data.0'))->toMatchArray(['id' => $id, 'status' => 'pending']);

    $fiche = ($this->lire)("/{$id}")->assertOk()->json('data');
    expect($fiche['lease'])->toMatchArray(['tenant_name' => 'Awa Diallo', 'starts_on' => '2026-01-01', 'duration_months' => 36, 'tacit_renewal' => false])
        ->and($fiche['lease']['rent'])->toBe(['amount' => 65000, 'currency' => 'EUR'])
        ->and($fiche['lease']['landlord_name'])->toBe('Agence du Port')
        ->and($fiche['signer']['name'])->toBe('Awa Diallo')
        ->and(array_keys($fiche))->toBe(['id', 'status', 'expires_at', 'created_at', 'signed_at', 'refused_at', 'refusal_reason', 'document', 'signer', 'lease', 'signature'])
        ->and(json_encode($fiche))->not->toContain($this->partie->id);

    $pdf = ($this->lire)("/{$id}/document")->assertOk();
    expect($pdf->headers->get('Cache-Control'))->toContain('no-store')->and($pdf->headers->get('Content-Type'))->toBe('application/pdf')
        ->and($pdf->getContent())->toBe(PDF_BAIL);

    $signee = ($this->signer)($id, null, null, true, false)->assertOk()->json('data');
    expect($signee)->toMatchArray(['status' => 'signed'])
        ->and($signee['signature'])->toMatchArray(['kind' => 'typed_name', 'name' => 'Awa Diallo'])
        ->and($signee['signed_at'])->not->toBeNull();
    Event::assertDispatched(LeaseSignatureSigned::class);

    $journal = DB::table('lease_signature_events')->orderBy('occurred_at')->orderBy('id')->get();
    $signature = $journal->firstWhere('kind', 'signed');
    expect($journal->pluck('kind')->sort()->values()->all())->toBe(['sent', 'signed', 'viewed'])
        ->and($signature->reauth_method)->toBe('password')->and($signature->ip)->not->toBeNull()
        ->and($signature->document_sha256)->toBe(hash('sha256', PDF_BAIL))
        ->and(json_decode($signature->data, true))->toMatchArray(['presented_sha256' => hash('sha256', PDF_BAIL)]);

    $bail = L::dans($this->org, fn () => Lease::query()->find($this->bail->id));
    expect($bail->status)->toBe(LeaseStatus::Draft)->and($bail->lock_version)->toBe($this->bail->lock_version)
        ->and(W::actions())->toContain('leases.signature_request.sent', 'leases.signature_request.signed');

    $agence = ($this->equipe)("/leases/{$this->bail->id}/signature-requests")->assertOk()->json('data');
    expect($agence)->toHaveCount(1)->and($agence[0])->toMatchArray(['status' => 'signed', 'signed_name' => 'Awa Diallo']);
});

it('refuse l\'envoi : bail signé, locataire sans compte, parcours déjà ouvert, fiche étrangère, rôle comptable', function (): void {
    ($this->envoyer)(null, (string) Str::uuid())->assertStatus(409);
    $sansCompte = T::partie($this->org);
    R::lier($this->org, $this->bail, $sansCompte, ['valid_from' => '2026-01-01']);
    ($this->envoyer)(null, $sansCompte->id)->assertUnprocessable()->assertJsonPath('code', 'lease_signature_signer_unreachable');

    ($this->envoyer)()->assertCreated();
    ($this->envoyer)()->assertConflict()->assertJsonPath('code', 'lease_signature_exists');
    ($this->envoyer)(null, null, $this->w['accountant'])->assertForbidden();
    expect(LeaseSignatureRequest::query()->withoutGlobalScopes()->count())->toBe(1);

    $signe = T::locataire($this->org);
    ($this->envoyer)($signe['lease']->id, $signe['party']->id)->assertConflict()->assertJsonPath('code', 'lease_signature_not_allowed');
    ($this->equipe)('/leases/'.(string) Str::uuid().'/signature-requests', 'postJson', ['party_id' => $this->partie->id])->assertNotFound();
});

it('n\'écrit rien quand le document ne peut pas être produit', function (): void {
    Http::swap(new Factory);
    Http::fake(['gotenberg.test/*' => Http::response('erreur', 500)]);

    ($this->envoyer)()->assertStatus(503)->assertJsonPath('code', 'lease_contract_unavailable');

    expect(DB::table('lease_signature_requests')->count())->toBe(0)->and(DB::table('lease_signature_events')->count())->toBe(0)
        ->and(Storage::disk('documents')->allFiles())->toBe([]);
});

it('exige un compte du bon espace, authentifié, et une ré-authentification récente pour signer', function (): void {
    $id = ($this->ouvrir)();

    auth()->forgetGuards();
    $this->getJson('/api/v1/tenant/lease-signatures')->assertUnauthorized();
    $this->getJson("/api/v1/tenant/lease-signatures/{$id}")->assertUnauthorized();
    $this->postJson("/api/v1/tenant/lease-signatures/{$id}/signature", [])->assertUnauthorized();
    $this->getJson("/api/v1/org/{$this->org->id}/leases/{$this->bail->id}/signature-requests")->assertUnauthorized();

    ($this->lire)('', $this->w['manager'])->assertForbidden();
    ($this->signer)($id, null, null, false)->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
    ($this->equipe)("/leases/{$this->bail->id}/signature-requests", 'getJson', [], $this->moi)->assertNotFound();
    expect(DB::table('lease_signature_requests')->where('status', 'signed')->count())->toBe(0);
});

it('répond 404 identique à tout autre compte, locataire ou organisation : lecture, document, signature, refus', function (): void {
    $id = ($this->ouvrir)();
    $autre = T::locataire($this->org)['user'];
    $etranger = T::locataire(T::organisation('Autre agence'))['user'];

    foreach ([$autre, $etranger] as $compte) {
        ($this->lire)("/{$id}", $compte)->assertNotFound()->assertJsonPath('code', 'lease_signature_not_found');
        ($this->lire)("/{$id}/document", $compte)->assertNotFound();
        ($this->signer)($id, null, $compte)->assertNotFound();
        ($this->ecrire)($id, 'refusal', ['reason' => 'clauses'], $compte)->assertNotFound();
        expect(($this->lire)('', $compte)->assertOk()->json('data'))->toBe([]);
    }

    $autreOrg = T::organisation('Autre agence');
    ($this->equipe)("/leases/{$this->bail->id}/signature-requests", 'getJson', [], L::titulaire($autreOrg))->assertNotFound();
    expect(DB::table('lease_signature_requests')->where('status', 'pending')->count())->toBe(1);
});

it('refuse un compte dont la fiche n\'est plus rattachée : plus aucun accès à la demande', function (): void {
    $id = ($this->ouvrir)();
    L::dans($this->org, fn () => Party::query()->whereKey($this->partie->id)->update(['user_id' => null]));
    T::locataire(T::organisation('Autre agence'), [], [], $this->moi);

    ($this->lire)("/{$id}")->assertNotFound();
    ($this->signer)($id)->assertNotFound();
});

it('valide la signature en liste blanche et refuse un document différent de celui présenté', function (): void {
    $id = ($this->ouvrir)();
    ($this->lire)("/{$id}/document")->assertOk();

    ($this->ecrire)($id, 'signature', ['agree' => false, 'signature_kind' => 'typed_name', 'document_sha256' => hash('sha256', PDF_BAIL)])->assertUnprocessable();
    ($this->ecrire)($id, 'signature', ['agree' => true, 'signature_kind' => 'scribble', 'document_sha256' => hash('sha256', PDF_BAIL)])->assertUnprocessable();
    ($this->ecrire)($id, 'signature', ['agree' => true, 'signature_kind' => 'typed_name', 'document_sha256' => 'abc'])->assertUnprocessable();
    ($this->ecrire)($id, 'signature', ['agree' => true, 'signature_kind' => 'typed_name'])->assertUnprocessable();
    ($this->signer)($id, hash('sha256', 'autre'))->assertConflict()->assertJsonPath('code', 'lease_signature_document_mismatch');

    ($this->ecrire)($id, 'signature', ['agree' => true, 'signature_kind' => 'typed_name', 'document_sha256' => hash('sha256', PDF_BAIL), 'signed_name' => 'Usurpateur', 'signed_at' => '2020-01-01'])->assertOk();
    $demande = LeaseSignatureRequest::query()->withoutGlobalScopes()->find($id);
    expect($demande->signed_name)->toBe('Awa Diallo')->and($demande->signed_at->isSameDay(now()))->toBeTrue();
});

it('ne signe qu\'une fois : un rejeu est refusé sans second événement', function (): void {
    $id = ($this->ouvrir)();
    ($this->signer)($id)->assertOk();

    ($this->signer)($id)->assertConflict()->assertJsonPath('code', 'lease_signature_closed');
    ($this->ecrire)($id, 'refusal', ['reason' => 'other'])->assertConflict()->assertJsonPath('code', 'lease_signature_closed');

    expect(DB::table('lease_signature_events')->where('kind', 'signed')->count())->toBe(1)->and(DB::table('lease_signature_events')->where('kind', 'refused')->count())->toBe(0);
});

it('enregistre un refus motivé : bail brouillon, précision chiffrée et hors audit, signature ensuite impossible', function (): void {
    Event::fake([LeaseSignatureRefused::class]);
    $id = ($this->ouvrir)();

    ($this->ecrire)($id, 'refusal', ['reason' => 'argent'])->assertUnprocessable();
    ($this->ecrire)($id, 'refusal', ['reason' => 'clauses', 'note' => str_repeat('x', 501)])->assertUnprocessable();
    $refus = ($this->ecrire)($id, 'refusal', ['reason' => 'rent_or_charges', 'note' => 'Le loyer ne correspond pas'])->assertOk()->json('data');

    expect($refus)->toMatchArray(['status' => 'refused', 'refusal_reason' => 'rent_or_charges'])
        ->and(DB::table('lease_signature_requests')->value('refusal_note'))->not->toContain('loyer')
        ->and((string) DB::table('audit_logs')->pluck('metadata')->implode(''))->not->toContain('Le loyer')
        ->and((string) DB::table('lease_signature_events')->pluck('data')->implode(''))->not->toContain('Le loyer')
        ->and(L::dans($this->org, fn () => Lease::query()->find($this->bail->id))->status)->toBe(LeaseStatus::Draft);
    Event::assertDispatched(LeaseSignatureRefused::class);

    ($this->signer)($id)->assertConflict();
    ($this->lire)("/{$id}/document")->assertConflict();
    $agence = ($this->equipe)("/leases/{$this->bail->id}/signature-requests")->assertOk()->json('data.0');
    expect($agence['status'])->toBe('refused')->and(json_encode($agence))->not->toContain('loyer ne');
    ($this->envoyer)()->assertCreated();
});

it('expire : statut calculé à la lecture, signature refusée, puis clôture par la commande planifiée', function (): void {
    $id = ($this->ouvrir)();
    $this->travelTo(now()->addDays(8));

    expect(($this->lire)("/{$id}")->assertOk()->json('data.status'))->toBe('expired')
        ->and(($this->lire)('')->json('data.0.status'))->toBe('expired');
    ($this->signer)($id)->assertConflict()->assertJsonPath('code', 'lease_signature_closed');
    expect(DB::table('lease_signature_requests')->value('status'))->toBe('expired')->and(DB::table('lease_signature_events')->where('kind', 'expired')->count())->toBe(1);

    $second = ($this->envoyer)()->assertCreated()->json('data.id');
    $this->travelTo(now()->addDays(8));
    expect(app(ExpireSignatureRequests::class)->handle(CarbonImmutable::now()))->toBe(1)->and(app(ExpireSignatureRequests::class)->handle(CarbonImmutable::now()))->toBe(0)
        ->and(DB::table('lease_signature_requests')->where('id', $second)->value('status'))->toBe('expired');
});

it('remplace la demande quand le bail change après l\'envoi, et ne laisse plus signer', function (): void {
    $id = ($this->ouvrir)();
    $courant = L::dans($this->org, fn () => Lease::query()->find($this->bail->id));

    ($this->equipe)("/leases/{$this->bail->id}", 'patchJson', ['lock_version' => $courant->lock_version, 'note' => 'modifié'])->assertOk();

    expect(DB::table('lease_signature_requests')->value('status'))->toBe('superseded')->and(DB::table('lease_signature_events')->where('kind', 'superseded')->count())->toBe(1)
        ->and(($this->lire)("/{$id}")->json('data.status'))->toBe('superseded');
    ($this->signer)($id)->assertConflict()->assertJsonPath('code', 'lease_signature_closed');
    ($this->lire)("/{$id}/document")->assertConflict();
    ($this->envoyer)()->assertCreated();
});

it('annule côté agence, de façon rejouable, et refuse d\'annuler une signature acquise', function (): void {
    $id = ($this->ouvrir)();

    ($this->equipe)("/leases/{$this->bail->id}/signature-requests/{$id}", 'deleteJson')->assertOk()->assertJsonPath('data.status', 'cancelled');
    ($this->equipe)("/leases/{$this->bail->id}/signature-requests/{$id}", 'deleteJson')->assertOk()->assertJsonPath('data.status', 'cancelled');
    expect(DB::table('lease_signature_events')->where('kind', 'cancelled')->count())->toBe(1);
    ($this->signer)($id)->assertConflict();
    ($this->equipe)("/leases/{$this->bail->id}/signature-requests/{$id}", 'deleteJson', [], $this->w['accountant'])->assertForbidden();

    $deux = ($this->envoyer)()->assertCreated()->json('data.id');
    ($this->signer)($deux)->assertOk();
    ($this->equipe)("/leases/{$this->bail->id}/signature-requests/{$deux}", 'deleteJson')->assertConflict()->assertJsonPath('code', 'lease_signature_closed');
    ($this->equipe)("/leases/{$this->bail->id}/signature-requests/".(string) Str::uuid(), 'deleteJson')->assertNotFound();
});

it('refuse de signer un document dont le contenu conservé a changé', function (): void {
    $id = ($this->ouvrir)();
    $fichier = Storage::disk('documents')->allFiles()[0];
    Storage::disk('documents')->put($fichier, 'contenu altéré');

    ($this->lire)("/{$id}/document")->assertConflict()->assertJsonPath('code', 'lease_signature_document_altered');
    ($this->signer)($id)->assertConflict()->assertJsonPath('code', 'lease_signature_document_altered');
    expect(DB::table('lease_signature_requests')->value('status'))->toBe('pending');
});

it('fige la preuve en base : demande close, colonnes cœur et journal ne se modifient ni ne se suppriment', function (): void {
    $id = ($this->ouvrir)();
    expect(fn () => DB::table('lease_signature_requests')->where('id', $id)->update(['document_sha256' => str_repeat('a', 64)]))->toThrow(QueryException::class)
        ->and(fn () => DB::table('lease_signature_requests')->where('id', $id)->update(['expires_at' => now()->addYear()]))->toThrow(QueryException::class);

    ($this->signer)($id)->assertOk();
    expect(fn () => DB::table('lease_signature_requests')->where('id', $id)->update(['status' => 'pending']))->toThrow(QueryException::class)
        ->and(fn () => DB::table('lease_signature_requests')->where('id', $id)->update(['signed_name' => 'Autre']))->toThrow(QueryException::class)
        ->and(fn () => DB::table('lease_signature_requests')->where('id', $id)->delete())->toThrow(QueryException::class)
        ->and(fn () => DB::table('lease_signature_events')->update(['kind' => 'sent']))->toThrow(QueryException::class)
        ->and(fn () => DB::table('lease_signature_events')->delete())->toThrow(QueryException::class);
});

it('plafonne la lecture du document', function (): void {
    $id = ($this->ouvrir)();

    foreach (range(1, 30) as $_) {
        ($this->lire)("/{$id}/document")->assertOk();
    }

    ($this->lire)("/{$id}/document")->assertStatus(429);
});

it('refuse la signature sans lecture du document par ce compte, et accepte après lecture', function (): void {
    $id = ($this->ouvrir)();

    ($this->signer)($id, null, null, true, false)->assertConflict()->assertJsonPath('code', 'lease_signature_not_viewed');
    expect(DB::table('lease_signature_requests')->value('status'))->toBe('pending')->and(DB::table('lease_signature_events')->where('kind', 'signed')->count())->toBe(0);

    ($this->lire)("/{$id}")->assertOk();
    ($this->signer)($id, null, null, true, false)->assertConflict()->assertJsonPath('code', 'lease_signature_not_viewed');

    ($this->lire)("/{$id}/document")->assertOk();
    ($this->signer)($id, null, null, true, false)->assertOk()->assertJsonPath('data.status', 'signed');
});

it('ne compte que la lecture du compte qui signe, pas celle d\'un autre', function (): void {
    $id = ($this->ouvrir)();
    ($this->lire)("/{$id}/document")->assertOk();
    $autre = User::factory()->create();
    $demande = LeaseSignatureRequest::query()->withoutGlobalScopes()->find($id);

    expect(fn () => app(SignLeaseAsTenant::class)->handle($autre, $demande, hash('sha256', PDF_BAIL), SignatureKind::TypedName, new ProofContext('127.0.0.1', 'test', 'password')))
        ->toThrow(ApiProblem::class);
    expect(DB::table('lease_signature_requests')->value('status'))->toBe('pending');
});

it('signe le nom figé à l\'envoi ; une fiche renommée depuis remplace la demande', function (): void {
    $id = ($this->ouvrir)();
    L::dans($this->org, fn () => Party::query()->whereKey($this->partie->id)->update(['display_name' => 'Awa Diallo-Martin']));

    ($this->signer)($id)->assertConflict()->assertJsonPath('code', 'lease_signature_closed');
    expect(DB::table('lease_signature_requests')->value('status'))->toBe('superseded')->and(DB::table('lease_signature_requests')->value('signed_name'))->toBeNull()
        ->and(DB::table('lease_signature_events')->where('kind', 'superseded')->count())->toBe(1);

    $second = ($this->envoyer)()->assertCreated()->json('data.id');
    ($this->signer)($second)->assertOk()->assertJsonPath('data.signature.name', 'Awa Diallo-Martin');
});

it('conserve une précision de refus de 500 caractères accentués, chiffrée', function (): void {
    $id = ($this->ouvrir)();
    $note = str_repeat('é', 500);

    ($this->ecrire)($id, 'refusal', ['reason' => 'other', 'note' => $note])->assertOk();

    expect(LeaseSignatureRequest::query()->withoutGlobalScopes()->find($id)->refusal_note)->toBe($note)
        ->and(strlen((string) DB::table('lease_signature_requests')->value('refusal_note')))->toBeGreaterThan(500);
});

it('ne laisse pas refuser une demande échue ou remplacée : elle est close, jamais « refusée »', function (): void {
    $echue = ($this->ouvrir)();
    $this->travelTo(now()->addDays(8));
    ($this->ecrire)($echue, 'refusal', ['reason' => 'other'])->assertConflict()->assertJsonPath('code', 'lease_signature_closed');
    expect(DB::table('lease_signature_requests')->where('id', $echue)->value('status'))->toBe('expired')->and(DB::table('lease_signature_events')->where('kind', 'refused')->count())->toBe(0);
    $this->travelBack();

    $remplacee = ($this->envoyer)()->assertCreated()->json('data.id');
    DB::table('leases')->where('id', $this->bail->id)->increment('lock_version');
    ($this->ecrire)($remplacee, 'refusal', ['reason' => 'clauses'])->assertConflict()->assertJsonPath('code', 'lease_signature_closed');
    expect(DB::table('lease_signature_requests')->where('id', $remplacee)->value('status'))->toBe('superseded')->and(DB::table('lease_signature_events')->where('kind', 'refused')->count())->toBe(0);
});

it('refuse de valider un bail modifié après la signature du locataire, jusqu\'à une nouvelle signature', function (): void {
    ($this->signer)(($this->ouvrir)())->assertOk();
    $modifier = fn () => ($this->equipe)("/leases/{$this->bail->id}", 'patchJson', ['lock_version' => $this->bail->lock_version, 'note' => 'modifié'])->assertOk();
    $valider = fn () => ($this->equipe)("/leases/{$this->bail->id}/sign", 'postJson', ['signed_on' => now()->toDateString(), 'lock_version' => $this->bail->lock_version + 1]);
    $demandes = fn () => collect(($this->equipe)("/leases/{$this->bail->id}/signature-requests")->assertOk()->json('data'));
    $modifier();

    $valider()->assertConflict()->assertJsonPath('code', 'lease_signature_outdated');
    expect(DB::table('leases')->where('id', $this->bail->id)->value('status'))->toBe('draft')
        ->and($demandes()->pluck('lease_changed_since_sent')->all())->toBe([true]);

    $nouvelle = ($this->ouvrir)();
    $valider()->assertConflict()->assertJsonPath('code', 'lease_signature_outdated');
    ($this->signer)($nouvelle)->assertOk();

    expect($demandes()->firstWhere('id', $nouvelle)['lease_changed_since_sent'])->toBeFalse();
    $valider()->assertOk()->assertJsonPath('data.status', 'signed');
});

it('valide un bail signé par le locataire et inchangé depuis', function (): void {
    ($this->signer)(($this->ouvrir)())->assertOk();

    ($this->equipe)("/leases/{$this->bail->id}/sign", 'postJson', ['signed_on' => now()->toDateString(), 'lock_version' => $this->bail->lock_version])
        ->assertOk()->assertJsonPath('data.status', 'signed');
});

it('valide un bail modifié depuis la signature si le contrat signé hors application est joint', function (): void {
    ($this->signer)(($this->ouvrir)())->assertOk();
    DB::table('leases')->where('id', $this->bail->id)->increment('lock_version');
    $fichier = L::dans($this->org, fn () => app(DocumentStore::class)->store(FileSource::contents(PDF_BAIL), 'Contrat signé.pdf', FileCategory::Supporting));

    ($this->equipe)("/leases/{$this->bail->id}/sign", 'postJson', ['signed_on' => now()->toDateString(), 'lock_version' => $this->bail->lock_version + 1, 'signed_file_id' => $fichier->id])
        ->assertOk()->assertJsonPath('data.status', 'signed');
});

it('exige la nouvelle signature de chaque locataire en cours, pas de celui qui a quitté le bail', function (): void {
    ($this->signer)(($this->ouvrir)())->assertOk();
    $autreCompte = User::factory()->create();
    $autre = T::partie($this->org);
    L::dans($this->org, fn () => Party::query()->whereKey($autre->id)->update(['user_id' => $autreCompte->id]));
    R::lier($this->org, $this->bail, $autre, ['valid_from' => '2026-01-01']);
    $seconde = ($this->envoyer)(null, $autre->id)->assertCreated()->json('data.id');
    ($this->signer)($seconde, null, $autreCompte)->assertOk();
    DB::table('leases')->where('id', $this->bail->id)->increment('lock_version');
    $this->bail->lock_version++;
    ($this->signer)(($this->ouvrir)())->assertOk();
    $valider = fn () => ($this->equipe)("/leases/{$this->bail->id}/sign", 'postJson', ['signed_on' => now()->toDateString(), 'lock_version' => $this->bail->lock_version]);

    $valider()->assertConflict()->assertJsonPath('code', 'lease_signature_outdated');

    DB::table('lease_parties')->where('lease_id', $this->bail->id)->where('party_id', $autre->id)->update(['valid_to' => '2026-06-01']);
    $valider()->assertOk();
});
