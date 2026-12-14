'use client';

import { X } from 'lucide-react';
import type { ReactNode } from 'react';
import { Button } from '../Button/Button';
import { IconButton } from '../IconButton/IconButton';
import { Tooltip } from '../Tooltip/Tooltip';

export interface FilterToken {
  id: string;
  label: string;
  value: string;
  onRemove: () => void;
}

export interface FilterTokensProps {
  tokens: readonly FilterToken[];
  onClearAll: () => void;
  end?: ReactNode;
}

export function FilterTokens({ tokens, onClearAll, end }: FilterTokensProps) {
  if (tokens.length === 0) return null;
  return (
    <div role="region" aria-label="Filtres actifs" className="flex flex-wrap items-center gap-1.5 border-b border-line bg-page px-4 py-2">
      <span className="mr-0.5 text-caption text-fg-subtle">Filtres :</span>
      {tokens.map((token) => (
        <span key={token.id} className="inline-flex h-7 items-center gap-1 rounded-full bg-action-subtle pr-1 pl-2.5 text-[13px] leading-5 font-medium whitespace-nowrap text-action-on-subtle">
          {token.label} : <b className="font-semibold">{token.value}</b>
          <Tooltip content="Retirer">
            <IconButton label={`Retirer le filtre ${token.label}`} icon={X} size="xs" onClick={token.onRemove} />
          </Tooltip>
        </span>
      ))}
      <Button variant="ghost" size="sm" onClick={onClearAll} className="text-fg-danger!">
        Tout effacer
      </Button>
      {end ? <span className="ml-auto flex items-center gap-2">{end}</span> : null}
    </div>
  );
}
