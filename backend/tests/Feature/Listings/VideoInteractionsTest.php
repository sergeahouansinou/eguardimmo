<?php

declare(strict_types=1);

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Models\VideoComment;
use App\Modules\Listings\Models\VideoLike;
use App\Modules\Listings\Models\VideoReport;
use App\Modules\Listings\Models\VideoSave;
use App\Modules\Listings\Models\VideoShare;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\SuspensionReason;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Listings\VideoContext as V;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Storage::fake('listing_videos');
    Carbon::setTestNow('2026-12-22 10:00:00');
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org);
    $this->video = V::deposee($this->org, $this->annonce);
    $this->moi = M::voyageur();
    $this->base = "/api/v1/marketplace/videos/{$this->video->public_ref}";
});

afterEach(fn () => Carbon::setTestNow());

it('aime et retire son j\'aime : idempotent, compteur et état renvoyés', function (): void {
    $this->actingAs($this->moi);

    $this->putJson("{$this->base}/like")->assertOk()->assertExactJson(['data' => ['active' => true, 'count' => 1]]);
    $this->putJson("{$this->base}/like")->assertOk()->assertExactJson(['data' => ['active' => true, 'count' => 1]]);
    $this->actingAs(M::voyageur())->putJson("{$this->base}/like")->assertOk()->assertJsonPath('data.count', 2);
    $this->actingAs($this->moi)->deleteJson("{$this->base}/like")->assertOk()->assertExactJson(['data' => ['active' => false, 'count' => 1]]);
    $this->deleteJson("{$this->base}/like")->assertOk()->assertJsonPath('data.count', 1);

    expect(VideoLike::query()->count())->toBe(1)->and(VideoLike::query()->firstOrFail()->user_id)->not->toBe($this->moi->id);
});

it('enregistre et retire l\'enregistrement, sans toucher aux j\'aime', function (): void {
    $this->actingAs($this->moi);

    $this->putJson("{$this->base}/save")->assertOk()->assertExactJson(['data' => ['active' => true, 'count' => 1]]);
    $this->putJson("{$this->base}/save")->assertOk()->assertJsonPath('data.count', 1);
    expect(VideoSave::query()->count())->toBe(1)->and(VideoLike::query()->count())->toBe(0);

    $this->deleteJson("{$this->base}/save")->assertOk()->assertExactJson(['data' => ['active' => false, 'count' => 0]]);
    $this->getJson($this->base)->assertJsonPath('data.saved', false);
});

it('reflète j\'aime et enregistrement dans le flux du compte', function (): void {
    $this->actingAs($this->moi);
    $this->putJson("{$this->base}/like")->assertOk();
    $this->putJson("{$this->base}/save")->assertOk();

    $this->getJson($this->base)->assertJsonPath('data.liked', true)->assertJsonPath('data.saved', true)->assertJsonPath('data.likes', 1)->assertJsonPath('data.saves', 1);
});

it('exige un compte vérifié et refuse le jeton opérateur sur chaque écriture', function (string $methode, string $chemin, array $corps): void {
    $url = $this->base.$chemin;
    $this->json($methode, $url, $corps)->assertUnauthorized();

    $this->actingAs(User::factory()->unverified()->create());
    $this->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'email_unverified');

    $operateur = $this->moi->createToken('console', ['operator'])->plainTextToken;
    app('auth')->forgetGuards();
    $this->withToken($operateur)->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');

    expect(VideoLike::query()->count() + VideoSave::query()->count() + VideoShare::query()->count() + VideoComment::query()->count() + VideoReport::query()->count())->toBe(0);
})->with([
    'like' => ['PUT', '/like', []],
    'unlike' => ['DELETE', '/like', []],
    'save' => ['PUT', '/save', []],
    'unsave' => ['DELETE', '/save', []],
    'share' => ['POST', '/share', []],
    'comment' => ['POST', '/comments', ['text' => 'Bonjour']],
    'report' => ['POST', '/reports', ['reason' => 'spam']],
]);

it('répond 404 pour une vidéo inconnue, mal formée, retirée ou dont l\'annonce n\'est plus publiée', function (string $methode, string $chemin, array $corps): void {
    $cachee = V::deposee($this->org, M::annonce($this->org, [], ListingStatus::Archived));
    $retiree = V::deposee($this->org, $this->annonce, ['status' => VideoStatus::Removed]);
    $this->actingAs($this->moi);

    foreach (['aaaaaaaaaaaa', 'pas-une-ref', $this->video->id, $cachee->public_ref, $retiree->public_ref] as $ref) {
        $this->json($methode, "/api/v1/marketplace/videos/{$ref}{$chemin}", $corps)->assertNotFound();
    }

    expect(VideoLike::query()->count() + VideoSave::query()->count() + VideoShare::query()->count() + VideoComment::query()->count() + VideoReport::query()->count())->toBe(0);
})->with([
    'like' => ['PUT', '/like', []],
    'unlike' => ['DELETE', '/like', []],
    'save' => ['PUT', '/save', []],
    'share' => ['POST', '/share', []],
    'comment' => ['POST', '/comments', ['text' => 'Bonjour']],
    'liste des commentaires' => ['GET', '/comments', []],
    'report' => ['POST', '/reports', ['reason' => 'spam']],
]);

it('compte un partage par compte et rend le lien à partager', function (): void {
    $this->actingAs($this->moi);

    $this->postJson("{$this->base}/share")->assertOk()->assertExactJson(['data' => ['url' => url($this->base), 'shares' => 1]]);
    $this->postJson("{$this->base}/share")->assertOk()->assertJsonPath('data.shares', 1);
    $this->actingAs(M::voyageur())->postJson("{$this->base}/share")->assertOk()->assertJsonPath('data.shares', 2);

    expect(VideoShare::query()->count())->toBe(2);
    $this->getJson($this->base)->assertJsonPath('data.shares', 2);
});

it('compose le lien de partage avec l\'adresse publique de SeBook quand elle est configurée', function (): void {
    config(['marketplace.sebook_public_url' => 'https://sebook.example/']);
    $this->actingAs($this->moi);

    $this->postJson("{$this->base}/share")->assertOk()->assertJsonPath('data.url', "https://sebook.example/videos/{$this->video->public_ref}");
});

it('publie un commentaire : forme exacte, auteur abrégé, texte rogné', function (): void {
    $this->moi->forceFill(['name' => 'Ariane Euri'])->save();
    $this->actingAs($this->moi);

    $reponse = $this->postJson("{$this->base}/comments", ['text' => '  Le jardin est-il clôturé ?  '])->assertCreated();

    $commentaire = VideoComment::query()->firstOrFail();
    expect($reponse->json())->toBe(['data' => [
        'id' => $commentaire->id,
        'author' => ['name' => 'Ariane E.', 'initials' => 'AE'],
        'text' => 'Le jardin est-il clôturé ?',
        'created_at' => '2026-12-22T10:00:00+00:00',
        'parent_id' => null,
        'mine' => true,
    ]])->and($commentaire->user_id)->toBe($this->moi->id);
});

it('liste les commentaires du plus ancien au plus récent, avec total, mine et pagination', function (): void {
    $autre = M::voyageur();
    $autre->forceFill(['name' => 'John Dupont'])->save();
    $premier = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'Très belle maison.']);
    $reponse = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id, 'parent_id' => $premier->id, 'body' => 'Merci !']);
    $troisieme = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'Disponible ?']);
    VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'Masqué', 'deleted_at' => now()]);
    VideoComment::query()->create(['video_id' => V::deposee($this->org, M::annonce($this->org))->id, 'user_id' => $autre->id, 'body' => 'Autre vidéo']);

    $anonyme = $this->getJson("{$this->base}/comments?per_page=2")->assertOk();
    expect($anonyme->json('data'))->toBe([
        ['id' => $premier->id, 'author' => ['name' => 'John D.', 'initials' => 'JD'], 'text' => 'Très belle maison.', 'created_at' => '2026-12-22T10:00:00+00:00', 'parent_id' => null, 'mine' => false],
        ['id' => $reponse->id, 'author' => ['name' => $anonyme->json('data.1.author.name'), 'initials' => $anonyme->json('data.1.author.initials')], 'text' => 'Merci !', 'created_at' => '2026-12-22T10:00:00+00:00', 'parent_id' => $premier->id, 'mine' => false],
    ])->and($anonyme->json('meta.has_more'))->toBeTrue()->and($anonyme->json('meta.total'))->toBe(3)->and($anonyme->json('total'))->toBe(3);

    $this->actingAs($this->moi);
    $suite = $this->getJson("{$this->base}/comments?per_page=2&after=".urlencode((string) $anonyme->json('meta.next_cursor')))->assertOk();
    expect(array_column($suite->json('data'), 'id'))->toBe([$troisieme->id])->and($suite->json('meta.has_more'))->toBeFalse()->and($suite->json('meta.next_cursor'))->toBeNull();
    expect(array_column($this->getJson("{$this->base}/comments")->json('data'), 'mine'))->toBe([false, true, false]);
    $this->getJson($this->base)->assertJsonPath('data.comments', 3);
});

it('liste vide sans commentaire', function (): void {
    $this->getJson("{$this->base}/comments")->assertOk()->assertExactJson(['data' => [], 'meta' => ['has_more' => false, 'next_cursor' => null, 'total' => 0], 'total' => 0]);
});

it('affiche « Voyageur » pour un auteur au compte supprimé', function (): void {
    $auteur = M::voyageur();
    VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $auteur->id, 'body' => 'Salut']);
    $auteur->delete();

    $this->getJson("{$this->base}/comments")->assertJsonPath('data.0.author', ['name' => 'Voyageur', 'initials' => 'V']);
});

it('valide la pagination des commentaires', function (string $requete): void {
    $this->getJson("{$this->base}/comments?{$requete}")->assertUnprocessable();
})->with(['per_page 51' => ['per_page=51'], 'per_page 0' => ['per_page=0'], 'curseur' => ['after=xx']]);

it('répond à un commentaire ; répondre à une réponse rattache à la racine', function (): void {
    $racine = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => M::voyageur()->id, 'body' => 'Racine']);
    $this->actingAs($this->moi);

    $reponse = $this->postJson("{$this->base}/comments", ['text' => 'Réponse', 'parent_id' => $racine->id])->assertCreated()->assertJsonPath('data.parent_id', $racine->id);
    $this->postJson("{$this->base}/comments", ['text' => '@ Réponse à la réponse', 'parent_id' => $reponse->json('data.id')])->assertCreated()->assertJsonPath('data.parent_id', $racine->id);
});

it('refuse un parent inconnu, mal formé, d\'une autre vidéo ou supprimé', function (): void {
    $autre = V::deposee($this->org, M::annonce($this->org));
    $etranger = VideoComment::query()->create(['video_id' => $autre->id, 'user_id' => $this->moi->id, 'body' => 'Ailleurs']);
    $supprime = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id, 'body' => 'Vieux', 'deleted_at' => now()]);
    $this->actingAs($this->moi);

    foreach ([(string) fake()->uuid(), $etranger->id, $supprime->id] as $parent) {
        $this->postJson("{$this->base}/comments", ['text' => 'Réponse', 'parent_id' => $parent])->assertNotFound()->assertJsonPath('code', 'video_comment_not_found');
    }
    $this->postJson("{$this->base}/comments", ['text' => 'Réponse', 'parent_id' => 'pas-un-uuid'])->assertUnprocessable()->assertJsonValidationErrors('parent_id');
    expect(VideoComment::query()->count())->toBe(1);
});

it('valide le texte d\'un commentaire : texte brut de 500 caractères, jamais vide', function (array $corps): void {
    $this->actingAs($this->moi);

    $this->postJson("{$this->base}/comments", $corps)->assertUnprocessable()->assertJsonValidationErrors('text');

    expect(VideoComment::query()->count())->toBe(0);
})->with([
    'absent' => [[]],
    'vide' => [['text' => '']],
    'espaces' => [['text' => "   \n  "]],
    'balises' => [['text' => 'voir <script>alert(1)</script>']],
    'caractère de contrôle' => [['text' => "a\x00b"]],
    'trop long' => [['text' => str_repeat('é', 501)]],
    'tableau' => [['text' => ['x']]],
]);

it('accepte 500 caractères et ignore auteur, vidéo et identifiant envoyés par le client', function (): void {
    $this->actingAs($this->moi);

    $this->postJson("{$this->base}/comments", ['text' => str_repeat('é', 500), 'user_id' => M::voyageur()->id, 'video_id' => (string) fake()->uuid(), 'id' => (string) fake()->uuid()])->assertCreated();

    $c = VideoComment::query()->firstOrFail();
    expect($c->user_id)->toBe($this->moi->id)->and($c->video_id)->toBe($this->video->id)->and(mb_strlen($c->body))->toBe(500);
});

it('supprime son commentaire et ses réponses : masqués, comptés en moins, audités', function (): void {
    $autre = M::voyageur();
    $racine = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id, 'body' => 'Mon commentaire']);
    $reponse = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'parent_id' => $racine->id, 'body' => 'Réponse']);
    $garde = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'Autre fil']);
    $this->actingAs($this->moi);

    $this->deleteJson("{$this->base}/comments/{$racine->id}")->assertNoContent();

    expect(VideoComment::query()->pluck('id')->all())->toBe([$garde->id])
        ->and(VideoComment::withTrashed()->count())->toBe(3)
        ->and(AuditLog::query()->where('action', 'listings.video.comment_deleted')->count())->toBe(1);
    $this->getJson("{$this->base}/comments")->assertJsonPath('total', 1);
    $this->deleteJson("{$this->base}/comments/{$racine->id}")->assertNotFound();
    expect($reponse->id)->not->toBeNull();
});

it('refuse de supprimer le commentaire d\'un autre compte, d\'une autre vidéo ou un identifiant mal formé', function (): void {
    $autre = M::voyageur();
    $sien = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'À lui']);
    $ailleurs = VideoComment::query()->create(['video_id' => V::deposee($this->org, M::annonce($this->org))->id, 'user_id' => $this->moi->id, 'body' => 'Ailleurs']);
    $this->deleteJson("{$this->base}/comments/{$sien->id}")->assertUnauthorized();
    $this->actingAs($this->moi);

    foreach ([$sien->id, $ailleurs->id, 'pas-un-uuid', (string) fake()->uuid()] as $id) {
        $this->deleteJson("{$this->base}/comments/{$id}")->assertNotFound()->assertJsonPath('code', 'video_comment_not_found');
    }

    expect(VideoComment::query()->count())->toBe(2);
});

it('laisse l\'auteur supprimer son commentaire même quand l\'annonce n\'est plus publiée', function (): void {
    $commentaire = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id, 'body' => 'Mon avis']);
    C::dans($this->org, fn () => $this->annonce->forceFill(['status' => ListingStatus::Archived])->save());
    $this->actingAs($this->moi);

    $this->deleteJson("{$this->base}/comments/{$commentaire->id}")->assertNoContent();

    expect(VideoComment::query()->count())->toBe(0);
});

it('limite les commentaires à dix par minute et par compte', function (): void {
    $this->actingAs($this->moi);

    foreach (range(1, 10) as $i) {
        expect($this->postJson("{$this->base}/comments", ['text' => "Commentaire {$i}"])->status())->toBe(201, "commentaire {$i}");
    }

    $this->postJson("{$this->base}/comments", ['text' => 'Onzième'])->assertTooManyRequests();
    $this->actingAs(M::voyageur())->postJson("{$this->base}/comments", ['text' => 'Autre compte'])->assertCreated();
});

it('signale une vidéo : accusé sans détail, statut ouvert, une fois par compte (409)', function (): void {
    $this->actingAs($this->moi);

    $reponse = $this->postJson("{$this->base}/reports", ['reason' => 'copyright', 'details' => '  Images volées.  '])->assertCreated();

    $signalement = VideoReport::query()->firstOrFail();
    expect($reponse->json())->toBe(['data' => ['id' => $signalement->id, 'reason' => 'copyright', 'created_at' => '2026-12-22T10:00:00+00:00']])
        ->and($signalement->details)->toBe('Images volées.')->and($signalement->status)->toBe(ReportStatus::Open)
        ->and($signalement->user_id)->toBe($this->moi->id)->and($signalement->video_id)->toBe($this->video->id);

    $this->postJson("{$this->base}/reports", ['reason' => 'spam'])->assertConflict()->assertJsonPath('code', 'video_report_already_submitted');
    expect(VideoReport::query()->count())->toBe(1)->and(VideoReport::query()->firstOrFail()->details)->toBe('Images volées.');

    $this->actingAs(M::voyageur())->postJson("{$this->base}/reports", ['reason' => 'spam'])->assertCreated();
    $this->actingAs($this->moi)->postJson('/api/v1/marketplace/videos/'.V::deposee($this->org, M::annonce($this->org))->public_ref.'/reports', ['reason' => 'spam'])->assertCreated();
});

it('accepte chaque motif de signalement et refuse les autres', function (): void {
    $this->actingAs($this->moi);
    foreach (['inappropriate', 'spam', 'copyright', 'violence', 'other'] as $motif) {
        $video = V::deposee($this->org, M::annonce($this->org));
        $this->postJson("/api/v1/marketplace/videos/{$video->public_ref}/reports", ['reason' => $motif])->assertCreated()->assertJsonPath('data.reason', $motif);
    }

    foreach ([[], ['reason' => 'scam'], ['reason' => ['spam']], ['reason' => 'spam', 'details' => '<b>x</b>'], ['reason' => 'spam', 'details' => str_repeat('a', 501)]] as $corps) {
        $this->postJson("{$this->base}/reports", $corps)->assertUnprocessable();
    }

    expect(VideoReport::query()->count())->toBe(5);
});

it('refuse à un gestionnaire de l\'agence de signaler sa propre vidéo', function (): void {
    $this->actingAs(C::titulaire($this->org))->postJson("{$this->base}/reports", ['reason' => 'spam'])->assertForbidden()->assertJsonPath('code', 'video_report_forbidden');
    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    $this->postJson("{$this->base}/reports", ['reason' => 'spam'])->assertForbidden();

    expect(VideoReport::query()->count())->toBe(0);
});

it('limite les signalements à dix par heure et par compte', function (): void {
    $this->actingAs($this->moi);

    foreach (range(1, 10) as $i) {
        $video = V::deposee($this->org, M::annonce($this->org));
        expect($this->postJson("/api/v1/marketplace/videos/{$video->public_ref}/reports", ['reason' => 'spam'])->status())->toBe(201, "signalement {$i}");
    }

    $this->postJson("{$this->base}/reports", ['reason' => 'spam'])->assertTooManyRequests();
});

it('refuse la suppression depuis le flux sans double authentification quand l\'organisation l\'impose', function (): void {
    $titulaire = C::titulaire($this->org);
    $this->org->forceFill(['two_factor_required' => true])->save();
    $titulaire->forceFill(['two_factor_confirmed_at' => null, 'two_factor_secret' => null])->save();
    $this->actingAs($titulaire);

    $this->deleteJson($this->base)->assertForbidden()->assertJsonPath('code', 'video_two_factor_required');

    expect(C::dans($this->org, fn () => ListingVideo::query()->findOrFail($this->video->id)->status))->toBe(VideoStatus::Published);
});

it('refuse la suppression depuis le flux quand l\'organisation est suspendue', function (): void {
    $this->org->forceFill(['suspended_at' => now(), 'suspension_reason' => SuspensionReason::cases()[0]])->save();
    $this->actingAs(C::titulaire($this->org));

    $this->deleteJson($this->base)->assertForbidden()->assertJsonPath('code', 'video_organization_suspended');

    expect(C::dans($this->org, fn () => ListingVideo::query()->findOrFail($this->video->id)->status))->toBe(VideoStatus::Published);
});

it('laisse un gestionnaire supprimer sa vidéo depuis le flux : fichiers effacés, audit, retirée du flux', function (): void {
    $this->actingAs(C::titulaire($this->org));

    $this->deleteJson($this->base)->assertNoContent();

    expect(C::dans($this->org, fn () => ListingVideo::query()->findOrFail($this->video->id)->status))->toBe(VideoStatus::Removed)
        ->and(Storage::disk('listing_videos')->exists($this->video->path))->toBeFalse()
        ->and(AuditLog::query()->where('action', 'listings.video.removed')->count())->toBe(1);
    $this->getJson('/api/v1/marketplace/videos')->assertJsonCount(0, 'data');
    $this->deleteJson($this->base)->assertNotFound();
});

it('refuse la suppression à un compte étranger ou comptable (403), la cache si la vidéo n\'est pas publique (404)', function (): void {
    $this->deleteJson($this->base)->assertUnauthorized();

    $this->actingAs($this->moi);
    $this->deleteJson($this->base)->assertForbidden()->assertJsonPath('code', 'video_forbidden');
    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->deleteJson($this->base)->assertForbidden();
    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->deleteJson($this->base)->assertForbidden();

    $privee = V::deposee($this->org, M::annonce($this->org, [], ListingStatus::Draft));
    $this->deleteJson("/api/v1/marketplace/videos/{$privee->public_ref}")->assertNotFound();
    expect(C::dans($this->org, fn () => ListingVideo::query()->where('status', VideoStatus::Published->value)->count()))->toBe(2)
        ->and(Storage::disk('listing_videos')->exists($this->video->path))->toBeTrue();
});

it('laisse l\'agence retirer une vidéo dont l\'annonce a été archivée', function (): void {
    $archivee = V::deposee($this->org, M::annonce($this->org, [], ListingStatus::Archived));
    $this->actingAs(C::titulaire($this->org));

    $this->deleteJson("/api/v1/marketplace/videos/{$archivee->public_ref}")->assertNoContent();
});

it('à la suppression du compte : j\'aime, enregistrements et partages effacés, commentaires vidés et masqués, détails de signalement effacés', function (): void {
    $autre = M::voyageur();
    VideoLike::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id]);
    VideoLike::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id]);
    VideoSave::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id]);
    VideoShare::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id]);
    $mien = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id, 'body' => 'Secret']);
    $reponse = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'parent_id' => $mien->id, 'body' => 'Réponse']);
    $ancien = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id, 'body' => 'Déjà supprimé', 'deleted_at' => now()]);
    $conserve = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'Autre fil']);
    VideoReport::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id, 'reason' => 'other', 'details' => 'Texte libre', 'status' => ReportStatus::Open]);

    AccountDeleted::dispatch($this->moi->id);

    expect(VideoLike::query()->count())->toBe(1)->and(VideoSave::query()->count())->toBe(0)->and(VideoShare::query()->count())->toBe(0)
        ->and(VideoComment::query()->pluck('id')->all())->toBe([$conserve->id])
        ->and(VideoComment::withTrashed()->findOrFail($mien->id)->body)->toBe('')
        ->and(VideoComment::withTrashed()->findOrFail($ancien->id)->body)->toBe('')
        ->and(VideoComment::withTrashed()->findOrFail($reponse->id)->trashed())->toBeTrue()
        ->and(VideoReport::query()->firstOrFail()->details)->toBeNull()->and(VideoReport::query()->firstOrFail()->reason->value)->toBe('other');
});
