<?php

declare(strict_types=1);

namespace App\Shared\Http;

/**
 * La règle `uuid` accepte les majuscules et MySQL compare sans tenir compte de la casse : l'identifiant du client est ramené
 * à la forme stockée (minuscules) avant validation, pour que ce qui est écrit soit relisible par clé.
 */
trait LowercasesUuids
{
    /**
     * @return list<string>
     */
    abstract protected function uuidFields(): array;

    protected function prepareForValidation(): void
    {
        $minuscules = [];

        foreach ($this->uuidFields() as $champ) {
            $valeur = $this->input($champ);

            if (is_string($valeur)) {
                $minuscules[$champ] = strtolower($valeur);
            }
        }

        $this->merge($minuscules);
    }
}
