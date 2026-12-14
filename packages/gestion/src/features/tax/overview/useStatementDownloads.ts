'use client';

import { useState } from 'react';
import type { ReactNode } from 'react';
import { runWithProof } from '../../activity/runWithProof';
import { saveBlob } from '../../finances/rent/download';
import { countText } from '../../finances/overview/pages';
import { errorMessage, useNotify } from '../../locataires/kit';
import { OrgApiError } from '../../orgapi/errors';
import { useOrgInfoSource } from '../../orgapi/source';
import { useTwoFactorProof } from '../../reauth';
import { useTaxSource } from '../source';
import { statementFilename } from './overviewView';
import type { MandantOverviewRow } from './schemas';

const ABANDONED = 'Téléchargement annulé : votre identité n’a pas été confirmée.';
const STOPPING = new Set(['rate_limited', 'forbidden', 'two_factor_required', 'unauthenticated']);

export function useStatementDownloads(): {
  busy: boolean;
  failure: string | null;
  dialog: ReactNode;
  download: (load: () => Promise<readonly MandantOverviewRow[]>, year: number, format: 'pdf' | 'csv') => Promise<void>;
} {
  const source = useTaxSource();
  const info = useOrgInfoSource();
  const notify = useNotify();
  const proof = useTwoFactorProof(info.confirmTwoFactor);
  const [busy, setBusy] = useState(false);
  const [failure, setFailure] = useState<string | null>(null);

  const download = async (load: () => Promise<readonly MandantOverviewRow[]>, year: number, format: 'pdf' | 'csv') => {
    setBusy(true);
    setFailure(null);
    try {
      const rows = (await load()).filter((row) => row.statement !== null);
      if (rows.length === 0) {
        setFailure('Aucun relevé généré à exporter pour ces lignes.');
        return;
      }
      let saved = 0;
      let problem = '';
      for (const row of rows) {
        const id = row.statement?.id ?? '';
        try {
          const blob = await runWithProof(proof, () => (format === 'pdf' ? source.statementPdf(id) : source.statementCsv(id)), ABANDONED);
          saveBlob(blob, statementFilename(year, row, format));
          saved += 1;
        } catch (error) {
          problem = errorMessage(error);
          if ((error instanceof Error && error.message === ABANDONED) || (error instanceof OrgApiError && STOPPING.has(error.kind))) break;
        }
      }
      if (saved > 0) notify({ title: 'Export prêt', description: countText(saved, 'fichier téléchargé.', 'fichiers téléchargés.') });
      if (saved < rows.length) setFailure(`${String(saved)} sur ${String(rows.length)} fichiers téléchargés. ${problem}`);
    } catch (error) {
      setFailure(errorMessage(error));
    } finally {
      setBusy(false);
    }
  };

  return { busy, failure, dialog: proof.dialog, download };
}
