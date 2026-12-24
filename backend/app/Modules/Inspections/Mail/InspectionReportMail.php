<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Mail;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Attachment;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

/**
 * Texte brut : la vue n'échappe pas le HTML (`{!! !!}` est voulu), mais le nom de l'organisation perd ses caractères de
 * contrôle. Le PDF n'est pas copié dans la charge utile de la file : il est relu dans Documents au moment de l'envoi.
 */
final class InspectionReportMail extends Mailable implements ShouldQueue
{
    public int $tries = 3;

    public readonly string $organisation;

    public function __construct(
        string $organisation,
        public readonly string $reference,
        public readonly bool $sortie,
        private readonly string $organizationId,
        private readonly string $fileId,
    ) {
        $this->organisation = trim((string) preg_replace('/[\p{Cc}\p{Cf}]+/u', ' ', $organisation));
    }

    public function envelope(): Envelope
    {
        return new Envelope(subject: "État des lieux {$this->reference} de {$this->organisation}");
    }

    public function content(): Content
    {
        return new Content(text: 'inspections::mail.report');
    }

    /**
     * @return list<Attachment>
     */
    public function attachments(): array
    {
        return [
            Attachment::fromData(
                fn (): string => app(CurrentOrganization::class)->run($this->organizationId, fn (): string => app(DocumentStore::class)->contents($this->fileId)),
                "etat-des-lieux-{$this->reference}.pdf",
            )->withMime('application/pdf'),
        ];
    }
}
