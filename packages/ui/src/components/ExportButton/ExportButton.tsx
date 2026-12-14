'use client';

import { ChevronDown, Download } from 'lucide-react';
import { cx } from '../../lib/cx';
import { Button } from '../Button/Button';
import type { ExportFormat } from '../ExportDialog/ExportDialog';
import { Icon } from '../Icon/Icon';
import { Menu, MenuContent, MenuItem, MenuTrigger } from '../Menu/Menu';

export interface ExportButtonProps {
  onExport: (format?: string) => void;
  formats?: readonly ExportFormat[];
  label?: string;
  disabled?: boolean;
}

const NO_FORMATS: readonly ExportFormat[] = [];

export function ExportButton({ onExport, formats = NO_FORMATS, label = 'Exporter', disabled = false }: ExportButtonProps) {
  const split = formats.length > 1;
  return (
    <span className="inline-flex">
      <Button variant="secondary" disabled={disabled} onClick={() => { onExport(); }} className={cx(split && 'rounded-r-none!')}>
        <Icon icon={Download} />
        {label}
      </Button>
      {split ? (
        <Menu>
          <MenuTrigger asChild>
            <Button variant="secondary" disabled={disabled} aria-label="Choisir le format d’export" className="rounded-l-none! border-l-0! px-2!">
              <Icon icon={ChevronDown} />
            </Button>
          </MenuTrigger>
          <MenuContent>
            {formats.map((format) => (
              <MenuItem key={format.value} disabled={format.unavailableReason !== undefined} onSelect={() => { onExport(format.value); }}>
                {format.label}
              </MenuItem>
            ))}
          </MenuContent>
        </Menu>
      ) : null}
    </span>
  );
}
