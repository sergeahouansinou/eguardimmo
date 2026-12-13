'use client';

import { Alert, Button, Card, CardTitle } from '@eguardimmo/ui';
import { useState } from 'react';
import { FilePicker } from '../../locataires/kit/FilePicker';
import { errorMessage, useNotify } from '../../locataires/kit';
import { LegalApiError } from './api/legalErrors';
import { useLegalPermissions, useLogoMutations } from './hooks';

const LOGO_TYPES = ['image/png', 'image/jpeg', 'image/webp'];
const LOGO_MAX_BYTES = 2 * 1024 * 1024;

export function validateLogo(file: File): string | null {
  if (!LOGO_TYPES.includes(file.type)) return 'Choisissez une image PNG, JPEG ou WebP.';
  if (file.size > LOGO_MAX_BYTES) return 'Le logo ne doit pas dépasser 2 Mo.';
  return null;
}

export function LegalLogoSection({ logoUrl, organizationName }: { logoUrl: string | null; organizationName: string }) {
  const permissions = useLegalPermissions();
  const { upload, remove } = useLogoMutations();
  const notify = useNotify();
  const [file, setFile] = useState<File | null>(null);
  const [failure, setFailure] = useState<string | null>(null);

  const run = async (action: () => Promise<void>, title: string) => {
    setFailure(null);
    try {
      await action();
      setFile(null);
      notify({ title, description: 'Il apparaît dans le choix de vos espaces.' });
    } catch (error) {
      setFailure(error instanceof LegalApiError ? error.message : errorMessage(error));
    }
  };

  return (
    <Card role="region" aria-labelledby="logo-organisation" className="gap-3 p-4">
      <CardTitle as="h2" id="logo-organisation">Logo</CardTitle>
      <div className="flex min-w-0 flex-wrap items-center gap-3">
        {logoUrl ? (
          <img
            src={logoUrl}
            alt={`Logo actuel de ${organizationName}`}
            width={64}
            height={64}
            className="size-16 shrink-0 rounded-md border border-line bg-scan object-contain p-1"
          />
        ) : (
          <span className="text-body text-fg-muted">Aucun logo déposé.</span>
        )}
      </div>
      {failure ? <Alert tone="danger" title="Logo non enregistré">{failure}</Alert> : null}
      {permissions.edit ? (
        <>
          <FilePicker
            label={logoUrl ? 'Remplacer le logo' : 'Nouveau logo'}
            hint="PNG, JPEG ou WebP, 2 Mo au maximum."
            accept={LOGO_TYPES.join(',')}
            validate={validateLogo}
            file={file}
            onFile={setFile}
          />
          <div className="flex flex-wrap justify-end gap-2">
            {logoUrl ? (
              <Button variant="ghost" loading={remove.isPending} onClick={() => { void run(() => remove.mutateAsync(), 'Logo retiré'); }}>
                Retirer le logo
              </Button>
            ) : null}
            <Button
              disabled={file === null}
              loading={upload.isPending}
              onClick={() => { if (file) void run(() => upload.mutateAsync(file), 'Logo enregistré'); }}
            >
              Enregistrer le logo
            </Button>
          </div>
        </>
      ) : null}
    </Card>
  );
}
