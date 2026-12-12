'use client';

import { Pin } from 'lucide-react';
import { cx } from '../../lib/cx';
import { IconButton } from '../IconButton/IconButton';

export interface PinControl {
  isPinned: (id: string) => boolean;
  toggle: (id: string) => void;
}

export function PinToggle({ id, label, pins, always = false }: { id: string; label: string; pins: PinControl; always?: boolean }) {
  const pinned = pins.isPinned(id);
  return (
    <IconButton
      variant="nav"
      size="xs"
      icon={Pin}
      label={pinned ? `Retirer ${label} des épinglés` : `Épingler ${label}`}
      aria-pressed={pinned}
      onClick={() => { pins.toggle(id); }}
      className={cx(
        'absolute top-1/2 right-1 -translate-y-1/2',
        pinned && 'text-nav-active [&_svg]:fill-current',
        !always && 'opacity-0 group-hover/item:opacity-100 group-focus-within/item:opacity-100 focus-visible:opacity-100',
      )}
    />
  );
}
