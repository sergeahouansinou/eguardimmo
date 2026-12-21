<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Enums;

use App\Shared\Http\ApiProblem;

enum ErrorCode: string
{
    private const int RETRY_AFTER_SECONDES = 30;

    case EntryNotFound = 'entry_not_found';
    case EntryUnbalanced = 'entry_unbalanced';
    case EntryInvalid = 'entry_invalid';
    case IdempotencyKeyReused = 'idempotency_key_reused';
    case EntryAlreadyReversed = 'entry_already_reversed';
    case EntryIsReversal = 'entry_is_reversal';
    case StatementTooLong = 'statement_too_long';
    case PeriodClosed = 'accounting_period_closed';
    case PeriodNotClosable = 'accounting_period_not_closable';
    case PeriodOrder = 'accounting_period_order';
    case AccountNotFound = 'account_not_found';
    case MatchNotFound = 'ledger_match_not_found';
    case MatchLineNotFound = 'ledger_match_line_not_found';
    case MatchInvalid = 'ledger_match_invalid';
    case MatchUnbalanced = 'ledger_match_unbalanced';
    case MatchLineTaken = 'ledger_match_line_taken';
    case ExportTooLarge = 'accounting_export_too_large';
    case ExportPeriodTooLong = 'accounting_export_period_too_long';
    case PdfUnavailable = 'accounting_pdf_unavailable';

    public function problem(?string $detail = null): ApiProblem
    {
        $entetes = $this === self::PdfUnavailable ? ['Retry-After' => (string) self::RETRY_AFTER_SECONDES] : [];

        return new ApiProblem($this->value, $this->status(), $this->title(), $detail ?? $this->detail(), $entetes);
    }

    public function status(): int
    {
        return match ($this) {
            self::EntryNotFound, self::AccountNotFound, self::MatchNotFound, self::MatchLineNotFound => 404,
            self::EntryUnbalanced, self::EntryInvalid, self::StatementTooLong, self::MatchInvalid, self::MatchUnbalanced, self::ExportTooLarge, self::ExportPeriodTooLong => 422,
            self::PdfUnavailable => 503,
            self::IdempotencyKeyReused, self::EntryAlreadyReversed, self::EntryIsReversal, self::PeriodClosed, self::PeriodNotClosable, self::PeriodOrder, self::MatchLineTaken => 409,
        };
    }

    public function title(): string
    {
        return match ($this) {
            self::EntryNotFound => 'Écriture introuvable',
            self::EntryUnbalanced => 'Écriture déséquilibrée',
            self::EntryInvalid => 'Écriture invalide',
            self::IdempotencyKeyReused => 'Clé d\'idempotence déjà utilisée',
            self::EntryAlreadyReversed => 'Écriture déjà contre-passée',
            self::EntryIsReversal => 'Contre-passation non contre-passable',
            self::StatementTooLong => 'Relevé trop long',
            self::PeriodClosed => 'Période comptable close',
            self::PeriodNotClosable => 'Clôture impossible',
            self::PeriodOrder => 'Clôture hors ordre',
            self::AccountNotFound => 'Compte introuvable',
            self::MatchNotFound => 'Lettrage introuvable',
            self::MatchLineNotFound => 'Ligne introuvable',
            self::MatchInvalid => 'Lettrage invalide',
            self::MatchUnbalanced => 'Lettrage déséquilibré',
            self::MatchLineTaken => 'Ligne déjà lettrée',
            self::ExportTooLarge => 'Export trop volumineux',
            self::ExportPeriodTooLong => 'Période trop longue pour un PDF',
            self::PdfUnavailable => 'Service PDF indisponible',
        };
    }

    public function detail(): string
    {
        return match ($this) {
            self::EntryNotFound => 'Cette écriture n\'existe pas ou n\'appartient pas à votre organisation.',
            self::EntryUnbalanced => 'Le total des débits doit égaler le total des crédits, devise par devise.',
            self::EntryInvalid => 'Cette écriture ne respecte pas les règles du grand livre.',
            self::IdempotencyKeyReused => 'Cette clé d\'idempotence a déjà servi pour une écriture différente.',
            self::EntryAlreadyReversed => 'Cette écriture a déjà été contre-passée à une autre date.',
            self::EntryIsReversal => 'Une contre-passation ne se contre-passe pas : passez une nouvelle écriture.',
            self::StatementTooLong => 'Ce relevé dépasse le nombre de lignes affichables : réduisez la période.',
            self::PeriodClosed => 'Cette date appartient à un mois clos : passez une écriture rectificative dans le mois ouvert.',
            self::PeriodNotClosable => 'Ce mois ne peut pas être clos : des contrôles bloquants échouent.',
            self::PeriodOrder => 'Seul le plus ancien mois ouvert peut être clos.',
            self::AccountNotFound => 'Ce compte n\'existe pas ou n\'appartient pas à votre organisation.',
            self::MatchNotFound => 'Ce lettrage n\'existe pas ou n\'appartient pas à votre organisation.',
            self::MatchLineNotFound => 'Une des lignes n\'existe pas ou n\'appartient pas à votre organisation.',
            self::MatchInvalid => 'Un lettrage porte sur au moins deux lignes du même compte, de la même partie et de la même devise.',
            self::MatchUnbalanced => 'Le total des débits doit égaler le total des crédits pour lettrer ces lignes.',
            self::MatchLineTaken => 'Une des lignes est déjà lettrée : délettrez-la d\'abord.',
            self::ExportTooLarge => 'Trop de lignes pour un export : réduisez la période.',
            self::ExportPeriodTooLong => 'Un PDF couvre au plus 731 jours : réduisez la période ou demandez un export CSV.',
            self::PdfUnavailable => 'Le service de génération des PDF ne répond pas : réessayez dans un instant.',
        };
    }
}
