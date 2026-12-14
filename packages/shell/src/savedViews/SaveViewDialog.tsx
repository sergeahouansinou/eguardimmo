'use client';

import { useState } from 'react';
import { Alert, Button, Checkbox, Dialog, DialogClose, DialogContent, TextField } from '@eguardimmo/ui';

export interface SaveViewDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  saving: boolean;
  error: string | null;
  onSave: (name: string, isShared: boolean) => void;
}

export function SaveViewDialog({ open, onOpenChange, saving, error, onSave }: SaveViewDialogProps) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent title="Enregistrer cette vue" description="Les filtres en cours seront retrouvés sous ce nom." className="max-w-[440px]">
        <SaveViewForm saving={saving} error={error} onSave={onSave} />
      </DialogContent>
    </Dialog>
  );
}

function SaveViewForm({ saving, error, onSave }: Pick<SaveViewDialogProps, 'saving' | 'error' | 'onSave'>) {
  const [name, setName] = useState('');
  const [isShared, setShared] = useState(false);
  const trimmed = name.trim();
  return (
    <form
      noValidate
      className="flex flex-col gap-3 p-4"
      onSubmit={(event) => {
        event.preventDefault();
        event.stopPropagation();
        if (trimmed !== '') onSave(trimmed, isShared);
      }}
    >
      {error ? <Alert tone="danger">{error}</Alert> : null}
      <TextField
        label="Nom de la vue"
        placeholder="Ex. Plus de 30 jours"
        maxLength={60}
        value={name}
        onChange={(event) => { setName(event.target.value); }}
        data-autofocus
      />
      <Checkbox label="Partager avec toute l’agence" checked={isShared} onChange={(event) => { setShared(event.target.checked); }} />
      <div className="flex flex-wrap justify-end gap-2">
        <DialogClose asChild>
          <Button variant="ghost">Annuler</Button>
        </DialogClose>
        <Button type="submit" loading={saving} disabled={trimmed === ''}>
          Enregistrer
        </Button>
      </div>
    </form>
  );
}
