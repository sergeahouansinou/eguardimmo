'use client';

import { Button, Card, Icon } from '@eguardimmo/ui';
import { Eye } from 'lucide-react';
import { useCallback } from 'react';
import { useReportPdf } from './hooks';
import { ActionError } from './parts';
import { DescriptionList } from '../locataires/kit';
import type { Report } from './model';

export function ReportPreview({ reportId }: { reportId: string }) {
  const pdf = useReportPdf();
  const blob = pdf.data;
  const attach = useCallback(
    (frame: HTMLIFrameElement | null) => {
      if (!frame || !blob) return undefined;
      const url = URL.createObjectURL(blob);
      frame.src = url;
      return () => { URL.revokeObjectURL(url); };
    },
    [blob],
  );
  return (
    <Card role="region" aria-label="Aperçu du PDF" className="gap-3">
      <h2 className="text-block-title text-fg">Aperçu du PDF</h2>
      {blob ? (
        <iframe ref={attach} title="Aperçu du PDF" className="h-[70vh] w-full rounded-md border border-line" />
      ) : (
        <Button variant="secondary" className="self-start" loading={pdf.isPending} onClick={() => { pdf.mutate(reportId); }}>
          <Icon icon={Eye} />
          Afficher l’aperçu
        </Button>
      )}
      {pdf.isError ? <ActionError title="Aperçu indisponible" error={pdf.error} /> : null}
    </Card>
  );
}

export function ReportContentsCard({ report }: { report: Report }) {
  return (
    <Card role="region" aria-label="Contenu du compte rendu" className="gap-3">
      <h2 className="text-block-title text-fg">Contenu</h2>
      <DescriptionList
        termWidth="140px"
        items={[
          { term: 'Lots', detail: report.units.length === 0 ? '—' : String(report.units.length) },
          { term: 'Quittances', detail: report.receipts === null ? '—' : String(report.receipts.length) },
        ]}
      />
    </Card>
  );
}
