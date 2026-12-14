'use client';

import { useState } from 'react';
import type { ReactNode } from 'react';
import { cx } from '../../lib/cx';
import { Button } from '../Button/Button';
import { Checkbox } from '../Checkbox/Checkbox';
import { Dialog, DialogClose, DialogContent } from '../Dialog/Dialog';
import { RadioGroup } from '../RadioGroup/RadioGroup';

export interface ExportFormat {
  value: string;
  label: string;
  description: string;
  unavailableReason?: string;
}

export interface ExportScope {
  value: string;
  label: string;
  count: number;
}

export interface ExportColumn {
  value: string;
  label: string;
}

export interface ExportChoice {
  format: string;
  scope: string;
  columns: string[];
}

export interface ExportDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  title: string;
  description: ReactNode;
  formats: readonly ExportFormat[];
  scopes: readonly ExportScope[];
  columns: readonly ExportColumn[];
  defaultColumns?: readonly string[] | undefined;
  note?: ReactNode;
  initialFormat?: string | undefined;
  children?: ReactNode;
  onExport: (choice: ExportChoice) => void;
}

function firstAvailable(formats: readonly ExportFormat[]): string {
  return formats.find((format) => format.unavailableReason === undefined)?.value ?? '';
}

function plural(count: number): string {
  return count > 1 ? 'lignes' : 'ligne';
}

export function ExportDialog({ open, onOpenChange, title, description, formats, scopes, columns, defaultColumns, note, initialFormat, children, onExport }: ExportDialogProps) {
  const [format, setFormat] = useState(() => initialFormat ?? firstAvailable(formats));
  const [wasOpen, setWasOpen] = useState(open);
  const [scope, setScope] = useState(() => scopes.find((item) => item.count > 0)?.value ?? scopes[0]?.value ?? '');
  const [chosen, setChosen] = useState<readonly string[]>(() => columns.map((column) => column.value).filter((value) => defaultColumns?.includes(value) ?? true));
  const rows = scopes.find((item) => item.value === scope)?.count ?? 0;
  const ready = format !== '' && rows > 0 && chosen.length > 0;
  if (open !== wasOpen) {
    setWasOpen(open);
    if (open && initialFormat !== undefined) setFormat(initialFormat);
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent title={title} description={description} className="max-w-xl">
        <div className="flex max-h-[70vh] flex-col gap-4 overflow-y-auto p-4">
          <div role="radiogroup" aria-label="Format" className="grid gap-2 sm:grid-cols-2">
            {formats.map((item) => {
              const selected = item.value === format;
              const disabled = item.unavailableReason !== undefined;
              return (
                <button
                  key={item.value}
                  type="button"
                  role="radio"
                  aria-checked={selected}
                  aria-label={item.label}
                  disabled={disabled}
                  onClick={() => { setFormat(item.value); }}
                  className={cx(
                    'flex min-w-0 flex-col gap-0.5 rounded-md border p-3 text-left focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus disabled:cursor-not-allowed disabled:opacity-60',
                    selected ? 'border-action bg-action-subtle' : 'border-line',
                  )}
                >
                  <span className="text-body-strong text-fg">{item.label}</span>
                  <span className="text-caption text-fg-subtle">{item.unavailableReason ?? item.description}</span>
                </button>
              );
            })}
          </div>
          <RadioGroup
            label="Lignes"
            options={scopes.map((item) => ({ value: item.value, label: item.label, disabled: item.count === 0 }))}
            value={scope}
            onValueChange={setScope}
            className="[&>div]:flex-col"
          />
          {children}
          <fieldset className="flex min-w-0 flex-col gap-1.5 border-0 p-0">
            <legend className="mb-1.5 p-0 text-caption text-fg-muted">Colonnes</legend>
            <div className="grid gap-1.5 sm:grid-cols-2">
              {columns.map((column) => (
                <Checkbox
                  key={column.value}
                  label={column.label}
                  checked={chosen.includes(column.value)}
                  onChange={(event) => {
                    setChosen((current) => (event.target.checked ? columns.map((item) => item.value).filter((value) => value === column.value || current.includes(value)) : current.filter((value) => value !== column.value)));
                  }}
                />
              ))}
            </div>
            {chosen.length === 0 ? <p role="alert" className="text-caption text-fg-danger">Choisissez au moins une colonne.</p> : null}
          </fieldset>
          {note ? <p className="text-caption text-fg-subtle">{note}</p> : null}
        </div>
        <div className="flex flex-wrap justify-end gap-2 border-t border-line px-4 py-3">
          <DialogClose asChild>
            <Button variant="secondary">Annuler</Button>
          </DialogClose>
          <Button
            disabled={!ready}
            onClick={() => { onExport({ format, scope, columns: [...chosen] }); }}
            data-autofocus
          >
            {`Exporter ${String(rows)} ${plural(rows)}`}
          </Button>
        </div>
      </DialogContent>
    </Dialog>
  );
}
