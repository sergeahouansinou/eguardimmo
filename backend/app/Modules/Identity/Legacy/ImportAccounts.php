<?php

declare(strict_types=1);

namespace App\Modules\Identity\Legacy;

use App\Modules\Identity\Enums\SuspensionReason;
use App\Modules\Identity\Models\User;
use App\Shared\Audit\RecordAudit;
use App\Shared\Legacy\LegacyImport;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use stdClass;

/**
 * Comptes de l'ancienne application. Écriture par le query builder : le cast « hashed » refuserait ou
 * rehacherait les empreintes bcrypt existantes, et les dates d'origine doivent être conservées.
 */
final readonly class ImportAccounts
{
    public function __construct(private RecordAudit $audit) {}

    public function handle(LegacyImport $import): void
    {
        $import->source('users')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            $import->once('users', (int) $ligne->id, 'user', fn (): ?string => $this->creer($import, $ligne));
        });
    }

    private function creer(LegacyImport $import, stdClass $ancien): ?string
    {
        $ancienId = (int) $ancien->id;
        $supprime = $ancien->deleted_at !== null;
        $adresse = Str::lower(trim((string) $ancien->email));
        $valide = filter_var($adresse, FILTER_VALIDATE_EMAIL, FILTER_FLAG_EMAIL_UNICODE) !== false;
        $creeLe = $ancien->created_at ?? now()->toDateTimeString();
        $id = (string) Str::uuid7(Carbon::parse($creeLe));

        if ($supprime) {
            $adresse = User::withDeletedMarker($adresse === '' ? 'compte' : $adresse, $id);
        } elseif (! $valide) {
            return $import->reject('users', $ancienId, 'user', 'adresse e-mail absente ou invalide : connexion impossible');
        }

        if (DB::table('users')->where('email', $adresse)->exists()) {
            return $import->reject('users', $ancienId, 'user', 'adresse e-mail déjà utilisée dans la nouvelle base');
        }

        $motDePasse = $supprime ? null : $this->empreinte($import, $ancienId, $ancien->password);
        $verifieLe = (int) $ancien->is_activated === 1 ? ($ancien->auth_code_used_at ?? $creeLe) : null;

        if (! $supprime && $verifieLe === null) {
            $import->anomaly('users', $ancienId, 'adresse jamais validée : à confirmer avant d\'entrer dans un espace');
        }

        $suspendu = in_array($ancien->status, ['suspended', 'banned'], true);

        if ($suspendu) {
            $import->anomaly('users', $ancienId, 'compte suspendu ou banni dans l\'ancienne application : repris suspendu, motif « security » posé, à confirmer');
        }

        DB::table('users')->insert([
            'suspended_at' => $suspendu ? ($ancien->updated_at ?? $creeLe) : null,
            'suspension_reason' => $suspendu ? SuspensionReason::Security->value : null,
            'id' => $id,
            'name' => $this->nom($import, $ancien, $adresse),
            'email' => $adresse,
            'email_verified_at' => $verifieLe,
            'password' => $motDePasse,
            'phone' => $supprime ? null : $this->telephone($import, $ancienId, $ancien->telephone),
            'created_at' => $creeLe,
            'updated_at' => $ancien->updated_at ?? $creeLe,
            'deleted_at' => $ancien->deleted_at,
        ]);

        if ((int) $ancien->is_platform_admin === 1) {
            $import->anomaly('users', $ancienId, 'administrateur de l\'ancienne plateforme : rôle opérateur non repris, à attribuer par commande');
        }

        $this->audit->handle(
            'identity.account.imported',
            metadata: ['legacy_id' => $ancienId, 'deleted' => $supprime],
            subject: User::withTrashed()->findOrFail($id),
        );

        return $id;
    }

    private function empreinte(LegacyImport $import, int $ancienId, ?string $empreinte): ?string
    {
        if ($empreinte !== null && preg_match('/^\$2y\$(?:1\d|2\d|3[01])\$[.\/A-Za-z0-9]{53}$/D', $empreinte) === 1) {
            return $empreinte;
        }

        $import->anomaly('users', $ancienId, 'mot de passe non repris : réinitialisation nécessaire');

        return null;
    }

    private function nom(LegacyImport $import, stdClass $ancien, string $adresse): string
    {
        $nom = Str::squish(trim((string) $ancien->firstname).' '.trim((string) $ancien->lastname));

        if ($nom === '') {
            $import->anomaly('users', (int) $ancien->id, 'nom absent : remplacé par le début de l\'adresse e-mail');
            $nom = Str::before($adresse, '@');
        }

        return mb_substr($nom, 0, 255);
    }

    private function telephone(LegacyImport $import, int $ancienId, ?string $brut): ?string
    {
        $numero = preg_replace('/[\s.\-()]/', '', (string) $brut) ?? '';

        if ($numero === '') {
            return null;
        }

        if (preg_match('/^\+[1-9]\d{6,14}$/D', $numero) !== 1) {
            $import->anomaly('users', $ancienId, 'téléphone non repris sur le compte : format international absent');

            return null;
        }

        return Crypt::encryptString($numero);
    }
}
