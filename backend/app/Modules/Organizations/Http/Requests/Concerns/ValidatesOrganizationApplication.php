<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests\Concerns;

use App\Modules\Organizations\Data\NewApplicationData;
use App\Modules\Organizations\Enums\ApplicationFileRole;
use App\Modules\Organizations\Enums\ApplicationSector;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Enums\VatRegime;
use App\Modules\Organizations\Support\ApplicationFiles;
use App\Modules\Organizations\Support\FrenchCompanyNumber;
use Closure;
use Illuminate\Http\UploadedFile;
use Illuminate\Validation\Rule;

trait ValidatesOrganizationApplication
{
    /**
     * Pays ouverts aux demandes : le SIREN et le SIRET sont des identifiants français.
     *
     * @return array<string, list<mixed>>
     */
    protected function applicationRules(bool $filesRequired): array
    {
        $texte = 'regex:/^[^\x00-\x1F\x7F<>]+$/u';

        $regles = [
            'kind' => ['required', Rule::enum(OrganizationKind::class)],
            'first_name' => ['required', 'string', 'max:60', $texte],
            'last_name' => ['required', 'string', 'max:60', $texte],
            'name' => ['required', 'string', 'min:2', 'max:160', $texte],
            'email' => ['required', 'string', 'email:rfc', 'max:120'],
            'sector' => ['required', Rule::enum(ApplicationSector::class)],
            'sector_other' => ['required_if:sector,other', 'prohibited_unless:sector,other', 'nullable', 'string', 'max:120', $texte],
            'country' => ['required', 'string', Rule::in(['FR'])],
            'siren' => ['required', 'string', 'regex:/^[0-9]{9}$/', function (string $attribut, mixed $valeur, Closure $echec): void {
                if (is_string($valeur) && ! FrenchCompanyNumber::validSiren($valeur)) {
                    $echec('Ce numéro SIREN n\'est pas valide.');
                }
            }],
            'siret' => ['nullable', 'string', 'regex:/^[0-9]{14}$/', function (string $attribut, mixed $valeur, Closure $echec): void {
                $siren = $this->input('siren');

                if (is_string($valeur) && ! FrenchCompanyNumber::validSiret($valeur, is_string($siren) ? $siren : null)) {
                    $echec('Ce numéro SIRET n\'est pas valide ou ne correspond pas au SIREN.');
                }
            }],
            'phone' => ['required', 'string', 'regex:/^\+33[1-9][0-9]{8}$/'],
            'address_line1' => ['required', 'string', 'max:200', $texte],
            'postal_code' => ['required', 'string', 'regex:/^[0-9]{5}$/'],
            'city' => ['required', 'string', 'max:120', $texte],
            'professional_card_number' => ['nullable', 'string', 'max:60', $texte],
            'vat_regime' => ['required', Rule::enum(VatRegime::class)],
            'terms_accepted' => ['required', 'accepted'],
        ];

        foreach (ApplicationFileRole::cases() as $role) {
            $regles[$role->value] = [$filesRequired && $role->required() ? 'required' : 'nullable', 'file', function (string $attribut, mixed $valeur, Closure $echec) use ($role): void {
                $refus = $valeur instanceof UploadedFile ? app(ApplicationFiles::class)->refusal($role, $valeur) : null;

                if ($refus !== null) {
                    $echec($refus);
                }
            }];
        }

        return $regles;
    }

    public function toData(): NewApplicationData
    {
        $autre = trim((string) $this->string('sector_other'));
        $siret = trim((string) $this->string('siret'));
        $carte = trim((string) $this->string('professional_card_number'));

        return new NewApplicationData(
            OrganizationKind::from((string) $this->string('kind')),
            trim((string) $this->string('first_name')),
            trim((string) $this->string('last_name')),
            trim((string) $this->string('name')),
            mb_strtolower(trim((string) $this->string('email'))),
            ApplicationSector::from((string) $this->string('sector')),
            $autre === '' ? null : $autre,
            (string) $this->string('country'),
            (string) $this->string('siren'),
            $siret === '' ? null : $siret,
            (string) $this->string('phone'),
            trim((string) $this->string('address_line1')),
            (string) $this->string('postal_code'),
            trim((string) $this->string('city')),
            $carte === '' ? null : $carte,
            VatRegime::from((string) $this->string('vat_regime')),
        );
    }

    /**
     * @return array<string, UploadedFile>
     */
    public function applicationFiles(): array
    {
        $fichiers = [];

        foreach (ApplicationFileRole::cases() as $role) {
            $fichier = $this->file($role->value);

            if ($fichier instanceof UploadedFile) {
                $fichiers[$role->value] = $fichier;
            }
        }

        return $fichiers;
    }
}
