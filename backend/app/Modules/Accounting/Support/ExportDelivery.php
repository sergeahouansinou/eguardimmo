<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use App\Modules\Accounting\Data\ExportDocumentData;
use App\Modules\Accounting\Data\ExportFileData;
use App\Modules\Accounting\Enums\ErrorCode;
use App\Modules\Accounting\Enums\ExportFormat;
use App\Shared\Audit\RecordAudit;
use Carbon\CarbonImmutable;

final readonly class ExportDelivery
{
    public const int PDF_JOURS_MAX = 731;

    public function __construct(
        private ExportHtml $html,
        private PdfRenderer $pdf,
        private RecordAudit $audit,
    ) {}

    public function assertPeriod(ExportFormat $format, CarbonImmutable $from, CarbonImmutable $to): void
    {
        if ($format === ExportFormat::Pdf && $from->diffInDays($to, true) + 1 > self::PDF_JOURS_MAX) {
            throw ErrorCode::ExportPeriodTooLong->problem();
        }
    }

    public static function maxRows(): int
    {
        return (int) config('accounting.export_max_rows');
    }

    /**
     * @param  array<string, string|null>  $scope  identifiants (UUID) du compte, du tiers ou du bail exporté
     * @param  string  $type  ledger, trial_balance ou lease_statement (journal d'audit, sans donnée personnelle)
     */
    public function deliver(ExportDocumentData $document, ExportFormat $format, string $type, string $filenamePrefix, CarbonImmutable $from, CarbonImmutable $to, array $scope = []): ExportFileData
    {
        if ($document->lineCount > self::maxRows()) {
            throw ErrorCode::ExportTooLarge->problem();
        }

        $contenu = $format === ExportFormat::Pdf ? $this->pdf->render($this->html->render($document)) : ExportCsv::render($document);

        $this->audit->handle('accounting.export.generated', metadata: [...$scope, 'type' => $type, 'format' => $format->value, 'rows' => $document->lineCount, 'from' => $from->format('Y-m-d'), 'to' => $to->format('Y-m-d')]);

        return new ExportFileData($contenu, $format->mimeType(), sprintf('%s-%s-%s.%s', $filenamePrefix, $from->format('Y-m-d'), $to->format('Y-m-d'), $format->value));
    }
}
