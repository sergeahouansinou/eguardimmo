<?php

declare(strict_types=1);

namespace App\Modules\Payments\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Commission de la plateforme par paiement réussi, par pays du siège de l'organisation (ADR 0043) : versionnée, jamais modifiée ; la ligne
 * en vigueur à la création de l'intention y est figée.
 *
 * @property string $id
 * @property string $country
 * @property string $currency
 * @property int $amount_excl_tax
 * @property int $vat_rate_pcm
 * @property Carbon $effective_from
 * @property string|null $created_by_user_id
 */
final class PaymentFeeSchedule extends Model
{
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $fillable = ['country', 'currency', 'amount_excl_tax', 'vat_rate_pcm', 'effective_from', 'created_by_user_id'];

    protected function casts(): array
    {
        return ['amount_excl_tax' => 'integer', 'vat_rate_pcm' => 'integer', 'effective_from' => 'datetime'];
    }

    public function amountInclTax(): int
    {
        return $this->amount_excl_tax + intdiv($this->amount_excl_tax * $this->vat_rate_pcm + 50000, 100000);
    }
}
